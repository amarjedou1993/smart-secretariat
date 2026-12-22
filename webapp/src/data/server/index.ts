import type { OpenApi } from '../api';
import { adminCommands } from './admin';
import { serverAuth } from './auth';
import { ServerLink } from './link';
import { receptionCommands } from './reception';
import { staffCommands } from './staff';

/** The ministry's own server, at the address this page came from. */
export function server() {
  const link = new ServerLink();
  const openApi: OpenApi = () => ({ ...receptionCommands(link), ...staffCommands(link), ...adminCommands(link) });
  return { auth: serverAuth(link), openApi };
}
