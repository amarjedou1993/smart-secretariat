/** The demo's pictures, by the path the records use for them. */
const files = import.meta.glob<string>('../assets/demo/**/*.jpg', {
  eager: true,
  query: '?url',
  import: 'default',
});

/**
 * The address of a record's picture, or null. Records are data typed by
 * people: only our own files and embedded images are ever loaded, so a record
 * cannot make the page call another site.
 */
export function photoUrl(raw?: string | null): string | null {
  if (!raw) return null;
  if (raw.startsWith('asset:assets/demo/')) {
    return files[raw.replace('asset:', '../')] ?? null;
  }
  return /^data:image\/(jpeg|png|webp);base64,/.test(raw) || /^\/api\/files\/[\w-]+$/.test(raw)
    ? raw
    : null;
}
