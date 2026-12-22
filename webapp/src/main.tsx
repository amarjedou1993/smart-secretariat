import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { App } from './app/App';
import { fakeMedia, webRtcMedia } from './lib/callMedia';
import './styles/app.css';
import './styles/pages.css';
import './styles/features.css';

const root = createRoot(document.getElementById('root')!);

// Each build carries only its own data source: the demo never holds a server
// address, and the real build never holds the demo accounts.
if (import.meta.env.VITE_BACKEND === 'demo') {
  const { demoAuth, demoPassword, demoStore, demoUsers } = await import('./data/demo');
  root.render(
    <StrictMode>
      <App
        auth={demoAuth()}
        store={demoStore(new Date(), true)}
        media={fakeMedia}
        demo={{ password: demoPassword, users: demoUsers }}
      />
    </StrictMode>,
  );
} else {
  const { firebaseAuth, firebaseStore } = await import('./data/firebase');
  // Two devices of the online demo find each other through a public STUN
  // server, which sees their addresses only. The ministry's network needs none.
  const media = webRtcMedia([{ urls: 'stun:stun.l.google.com:19302' }]);
  root.render(
    <StrictMode>
      <App auth={firebaseAuth} store={firebaseStore} media={media} />
    </StrictMode>,
  );
}
