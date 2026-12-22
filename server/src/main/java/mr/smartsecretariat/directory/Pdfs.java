package mr.smartsecretariat.directory;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.util.Set;
import mr.smartsecretariat.common.ApiException;
import org.apache.pdfbox.Loader;
import org.apache.pdfbox.cos.COSArray;
import org.apache.pdfbox.cos.COSDictionary;
import org.apache.pdfbox.cos.COSName;

/** Writes a PDF again with its pages only: no script, action, form or attached file. */
final class Pdfs {
  private static final int MAX_PAGES = 500;

  /** OCProperties: which layers are hidden. */
  private static final Set<String> KEPT =
      Set.of("Type", "Pages", "Version", "Lang", "PageLabels", "OCProperties");

  /** The kinds of annotation that only draw something. */
  private static final Set<String> DRAWN =
      Set.of(
          "Text", "FreeText", "Line", "Square", "Circle", "Polygon", "PolyLine", "Highlight",
          "Underline", "Squiggly", "StrikeOut", "Stamp", "Caret", "Ink");

  private Pdfs() {}

  static byte[] clean(byte[] bytes) {
    try (var doc = Loader.loadPDF(bytes)) {
      if (doc.isEncrypted()) throw ApiException.invalid("locked-pdf");
      var pages = doc.getNumberOfPages();
      if (pages < 1 || pages > MAX_PAGES) throw ApiException.invalid("wrong-pdf");

      var catalog = doc.getDocumentCatalog().getCOSObject();
      for (var key : Set.copyOf(catalog.keySet())) {
        if (!KEPT.contains(key.getName())) {
          catalog.removeItem(key);
        }
      }
      for (var page : doc.getPages()) {
        var p = page.getCOSObject();
        p.removeItem(COSName.AA);
        p.removeItem(COSName.getPDFName("AF"));
        if (p.getDictionaryObject(COSName.ANNOTS) instanceof COSArray all) {
          p.setItem(COSName.ANNOTS, drawn(all));
        }
      }
      var out = new ByteArrayOutputStream();
      doc.save(out);
      return out.toByteArray();
    } catch (IOException | RuntimeException e) {
      if (e instanceof ApiException a) throw a;
      throw ApiException.invalid("wrong-pdf");
    }
  }

  private static COSArray drawn(COSArray all) {
    var out = new COSArray();
    for (var i = 0; i < all.size(); i++) {
      if (all.getObject(i) instanceof COSDictionary a
          && DRAWN.contains(String.valueOf(a.getNameAsString(COSName.SUBTYPE)))) {
        for (var key : Set.of("A", "AA", "Popup", "Parent", "AF")) {
          a.removeItem(COSName.getPDFName(key));
        }
        out.add(a);
      }
    }
    return out;
  }
}
