import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { App } from './app/App';
import './styles/app.css';

const root = createRoot(document.getElementById('root')!);

// Each build carries only its own data source: the demo never holds a server
// address, and the real build never holds the demo accounts.
if (import.meta.env.VITE_BACKEND === 'demo') {
  const { demoAuth, demoPassword, demoStore, demoUsers } = await import('./data/demo');
  root.render(
    <StrictMode>
      <App auth={demoAuth()} store={demoStore()} demo={{ password: demoPassword, users: demoUsers }} />
    </StrictMode>,
  );
} else {
  const { firebaseAuth, firebaseStore } = await import('./data/firebase');
  root.render(
    <StrictMode>
      <App auth={firebaseAuth} store={firebaseStore} />
    </StrictMode>,
  );
}
