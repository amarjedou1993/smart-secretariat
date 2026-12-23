/** How long a scrollbar stays after the last move. */
const REST = 900;

/**
 * Marks what is being scrolled with `data-scrolling`, so that its bar shows
 * while it moves and fades after (see « Scrollbars » in app.css).
 */
export function watchScrollbars(doc: Document = document): () => void {
  const timers = new Map<Element, ReturnType<typeof setTimeout>>();
  const onScroll = (e: Event) => {
    const el = e.target === doc ? doc.documentElement : e.target;
    if (!(el instanceof Element)) return;
    const running = timers.get(el);
    if (running) clearTimeout(running);
    else el.setAttribute('data-scrolling', '');
    timers.set(
      el,
      setTimeout(() => {
        el.removeAttribute('data-scrolling');
        timers.delete(el);
      }, REST),
    );
  };
  doc.addEventListener('scroll', onScroll, { capture: true, passive: true });
  return () => {
    doc.removeEventListener('scroll', onScroll, { capture: true });
    for (const [el, timer] of timers) {
      clearTimeout(timer);
      el.removeAttribute('data-scrolling');
    }
    timers.clear();
  };
}
