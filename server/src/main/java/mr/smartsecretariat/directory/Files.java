package mr.smartsecretariat.directory;

import java.awt.Color;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.util.Set;
import java.util.concurrent.Semaphore;
import javax.imageio.IIOImage;
import javax.imageio.ImageIO;
import javax.imageio.ImageWriteParam;
import mr.smartsecretariat.common.ApiException;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Table;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.folders.SignFolder;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.Permission;
import mr.smartsecretariat.security.Role;
import mr.smartsecretariat.security.User;
import mr.smartsecretariat.staff.Instructions.Instruction;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

/**
 * Pictures, speeches and voice notes. Each picture is decoded and written again as a plain JPEG, so nothing
 * hidden in the file survives (scripts, location of the photo). The apps must
 * turn it upright before sending it. A PDF is written again without anything
 * active; a sound is only checked, and never served as anything else.
 */
@RestController
@RequestMapping("/api/files")
@Transactional
public class Files {
  private static final String PATH = "/api/files/";
  private static final Set<String> FORMATS = Set.of("jpeg", "png");
  private static final int MAX_SIDE = 1600;
  private static final long MAX_PIXELS = 40_000_000;
  private static final int MAX_PICTURE = 8 * 1024 * 1024;
  private static final int MAX_VOICE = 6 * 1024 * 1024;

  private final Db db;
  private final Now now;
  // A large photo or PDF takes up to 160 MB while it is read.
  private final Semaphore slots = new Semaphore(3);

  public Files(Db db, Now now) {
    this.db = db;
    this.now = now;
  }

  public enum Kind {
    portrait,
    visit,
    folder,
    /** A PDF. */
    speech,
    /** A recorded instruction. */
    voice
  }

  @Table("files")
  record Stored(
      String id,
      Kind kind,
      Office hostId,
      String contentType,
      byte[] bytes,
      String createdBy,
      Instant createdAt) {}

  public record Uploaded(String url) {}

  @PostMapping
  public Uploaded upload(
      @AuthenticationPrincipal User me,
      @RequestParam Kind kind,
      @RequestParam(required = false) Office hostId,
      @RequestParam MultipartFile file)
      throws IOException {
    if (kind != Kind.portrait) {
      if (hostId == null) throw ApiException.invalid("invalid");
      switch (kind) {
        case visit -> me.mustReceiveFor(hostId);
        case speech ->
            User.must(me.inCabinet(hostId) || me.may(Permission.speeches, hostId));
        case voice -> me.mustBeInCabinet(hostId);
        default -> me.mustRunDesk(hostId);
      }
    } else {
      // The same portrait whatever the office.
      hostId = null;
    }
    var limit = kind == Kind.speech ? Long.MAX_VALUE : kind == Kind.voice ? MAX_VOICE : MAX_PICTURE;
    if (file.getSize() > limit) throw ApiException.invalid("file-too-large");
    var sent = file.getBytes();
    var f =
        switch (kind) {
          case speech -> stored(me, kind, hostId, "application/pdf", pdf(sent));
          case voice -> stored(me, kind, hostId, soundType(sent), sent);
          default -> stored(me, kind, hostId, "image/jpeg", redraw(sent));
        };
    db.insert(f);
    return new Uploaded(PATH + f.id);
  }

  private Stored stored(User me, Kind kind, Office hostId, String type, byte[] bytes) {
    return new Stored(Text.id(), kind, hostId, type, bytes, me.uid(), now.instant());
  }

  @GetMapping("/{id}")
  @Transactional(readOnly = true)
  public ResponseEntity<Resource> read(@AuthenticationPrincipal User me, @PathVariable String id) {
    var f = db.get(Stored.class, id);
    var allowed =
        switch (f.kind) {
          case portrait -> true;
          case visit -> me.inCabinet(f.hostId) || me.role() == Role.reception;
          case folder ->
              me.role() != Role.wallScreen
                  && (f.createdBy.equals(me.uid())
                      || db.list(SignFolder.class, "where photo = ?", PATH + id).stream()
                          .anyMatch(s -> s.visibleTo(me)));
          case speech -> me.readsSpeeches(f.hostId);
          case voice ->
              me.inCabinet(f.hostId)
                  || !db.list(
                          Instruction.class,
                          "where recordings @> jsonb_build_array(jsonb_build_object('file', ?::text)) and to_person_id = ?",
                          PATH + id,
                          me.personId())
                      .isEmpty();
        };
    // Not a 403: whoever may not see it should not learn it exists.
    if (!allowed) throw ApiException.notFound();
    return ResponseEntity.ok()
        .contentType(MediaType.parseMediaType(f.contentType))
        .cacheControl(
            f.kind == Kind.speech || f.kind == Kind.voice
                ? CacheControl.noStore()
                : CacheControl.maxAge(Duration.ofDays(1)).cachePrivate())
        // A resource and not bytes: browsers ask for a sound in parts.
        .body(new ByteArrayResource(f.bytes));
  }

  /** A record may only point to a file of this server, of the right kind and office. */
  public String check(String url, Kind kind, Office host) {
    var clean = Text.clean(url);
    if (clean == null) return null;
    var code = kind == Kind.speech || kind == Kind.voice ? "wrong-file" : "wrong-photo";
    if (!clean.startsWith(PATH)) throw ApiException.invalid(code);
    var f =
        db.find(Stored.class, clean.substring(PATH.length()))
            .orElseThrow(() -> ApiException.invalid(code));
    if (f.kind != kind || f.hostId != host) throw ApiException.invalid(code);
    return clean;
  }

  /** The file of a speech that was removed, unless another version uses it. */
  public void deleteUnused(String speech) {
    db.sql(
            "delete from files where id = ? and kind = 'speech'"
                + " and not exists (select 1 from speeches where file = ?)",
            speech.substring(PATH.length()),
            speech)
        .update();
  }

  private byte[] pdf(byte[] bytes) {
    slots.acquireUninterruptibly();
    try {
      return Pdfs.clean(bytes);
    } finally {
      slots.release();
    }
  }

  /** Decided by the first bytes, not by what the app says: what Android and browsers record. */
  private static String soundType(byte[] b) {
    var head = new String(b, 0, Math.min(b.length, 12), StandardCharsets.ISO_8859_1);
    if (head.startsWith("ftyp", 4)) return "audio/mp4";
    if (head.startsWith("\u001aE\u00df\u00a3")) return "audio/webm";
    if (head.startsWith("OggS")) return "audio/ogg";
    throw ApiException.invalid("wrong-sound");
  }

  private byte[] redraw(byte[] bytes) throws IOException {
    slots.acquireUninterruptibly();
    try (var in = ImageIO.createImageInputStream(new ByteArrayInputStream(bytes))) {
      var readers = ImageIO.getImageReaders(in);
      if (!readers.hasNext()) throw ApiException.invalid("wrong-photo");
      var reader = readers.next();
      try {
        if (!FORMATS.contains(reader.getFormatName().toLowerCase())) {
          throw ApiException.invalid("wrong-photo");
        }
        reader.setInput(in, true, true);
        // Before decoding: a tiny file can announce a gigantic picture.
        long w = reader.getWidth(0), h = reader.getHeight(0);
        if (w * h > MAX_PIXELS) throw ApiException.invalid("photo-too-large");
        return jpeg(reader.read(0));
      } finally {
        reader.dispose();
      }
    } catch (IOException | IllegalArgumentException | IndexOutOfBoundsException e) {
      throw ApiException.invalid("wrong-photo");
    } finally {
      slots.release();
    }
  }

  private static byte[] jpeg(BufferedImage source) throws IOException {
    var scale = Math.min(1.0, (double) MAX_SIDE / Math.max(source.getWidth(), source.getHeight()));
    int w = Math.max(1, (int) Math.round(source.getWidth() * scale));
    int h = Math.max(1, (int) Math.round(source.getHeight() * scale));
    var image = new BufferedImage(w, h, BufferedImage.TYPE_INT_RGB);
    var g = image.createGraphics();
    var smooth = source.getScaledInstance(w, h, java.awt.Image.SCALE_AREA_AVERAGING);
    g.drawImage(scale < 1 ? smooth : source, 0, 0, Color.WHITE, null);
    g.dispose();
    var out = new ByteArrayOutputStream();
    var writer = ImageIO.getImageWritersByFormatName("jpeg").next();
    try (var to = ImageIO.createImageOutputStream(out)) {
      writer.setOutput(to);
      var p = writer.getDefaultWriteParam();
      p.setCompressionMode(ImageWriteParam.MODE_EXPLICIT);
      p.setCompressionQuality(.85f);
      writer.write(null, new IIOImage(image, null, null), p);
    } finally {
      writer.dispose();
    }
    return out.toByteArray();
  }
}
