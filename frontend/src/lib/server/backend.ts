import { BACKEND_URL } from '$app/env/private';
import { GoogleAuth } from 'google-auth-library';

const auth = new GoogleAuth();

export async function backendFetch(path: string, init: RequestInit = {}): Promise<Response> {
  const backendUrl = BACKEND_URL?.replace(/\/$/, '');
  if (!backendUrl) {
    throw new Error('BACKEND_URL is not configured');
  }

  const url = `${backendUrl}${path}`;
  const headers = new Headers(init.headers);

  if (backendUrl.startsWith('https://')) {
    const client = await auth.getIdTokenClient(backendUrl);
    const identityHeaders = await client.getRequestHeaders(url);
    for (const [name, value] of Object.entries(identityHeaders)) {
      if (value) headers.set(name, value);
    }
  }

  return fetch(url, { ...init, headers });
}
