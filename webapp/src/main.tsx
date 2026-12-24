import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { App } from './app/App';
import { fakeMedia, webRtcMedia } from './lib/callMedia';
import { watchScrollbars } from './lib/scrollbars';
import './styles/app.css';
import './styles/pages.css';
import './styles/features.css';
import './styles/sizes.css';
import './styles/layers.css';
import './styles/office.css';
import './styles/spoken.css';

watchScrollbars();
const root = createRoot(document.getElementById('root')!);

// Each build carries only its own data source: the demo never holds a server
// address, and the real build never holds the demo accounts.
if (import.meta.env.VITE_BACKEND === 'demo') {
  const { demoApi, demoAuth, demoPassword, demoStore, demoUsers } = await import('./data/demo');
  root.render(
    <StrictMode>
      <App
        auth={demoAuth()}
        openApi={demoApi(demoStore(new Date(), true))}
        media={fakeMedia}
        demo={{ password: demoPassword, users: demoUsers }}
      />
    </StrictMode>,
  );
} else if (import.meta.env.VITE_BACKEND === 'server') {
  const { server } = await import('./data/server');
  root.render(
    <StrictMode>
      {/* Both devices are on the ministry's network: nobody helps them meet. */}
      <App {...server()} media={webRtcMedia([])} />
    </StrictMode>,
  );
} else {
  const { firebaseApi, firebaseAuth } = await import('./data/firebase');
  // Two devices of the online demo find each other through a public STUN
  // server, which sees their addresses only. The ministry's network needs none.
  const media = webRtcMedia([{ urls: 'stun:stun.l.google.com:19302' }]);
  root.render(
    <StrictMode>
      <App auth={firebaseAuth} openApi={firebaseApi} media={media} />
    </StrictMode>,
  );
}
