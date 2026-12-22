/**
 * A portrait small enough to live inside the person's record: a centred
 * square of 320 px, the right way up, as a JPEG of about 30 KB. Null when the
 * file is not a readable image.
 */
export async function portraitOf(file: File): Promise<string | null> {
  const size = 320;
  try {
    const bitmap = await createImageBitmap(file, { imageOrientation: 'from-image' });
    const side = Math.min(bitmap.width, bitmap.height);
    const canvas = document.createElement('canvas');
    canvas.width = canvas.height = size;
    const g = canvas.getContext('2d')!;
    g.imageSmoothingQuality = 'high';
    g.drawImage(bitmap, (bitmap.width - side) / 2, (bitmap.height - side) / 2, side, side, 0, 0, size, size);
    bitmap.close();
    return canvas.toDataURL('image/jpeg', 0.82);
  } catch {
    return null;
  }
}
