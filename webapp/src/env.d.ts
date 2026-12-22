declare module '*.arb' {
  const words: Record<string, string>;
  export default words;
}
interface ImportMetaEnv {
  /** 'firebase' (default), 'server' (the ministry's own) or 'demo' (fictional data kept in memory). */
  readonly VITE_BACKEND?: string;
}
