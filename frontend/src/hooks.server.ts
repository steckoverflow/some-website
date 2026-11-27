import { timingSafeEqual } from 'node:crypto';
import { BASIC_AUTH_CREDENTIALS } from '$app/env/private';
import type { Handle } from '@sveltejs/kit/hooks';

export const handle: Handle = async ({ event, resolve }) => {
  if (event.url.pathname === '/health') {
    return resolve(event);
  }

  event.setHeaders({ 'Cache-Control': 'no-store' });

  const credentials = BASIC_AUTH_CREDENTIALS;
  if (!credentials) {
    return new Response('Basic authentication is not configured.', { status: 503 });
  }

  const expected = Buffer.from(`Basic ${Buffer.from(credentials).toString('base64')}`);
  const supplied = Buffer.from(event.request.headers.get('authorization') ?? '');
  const authenticated = expected.length === supplied.length && timingSafeEqual(expected, supplied);

  if (!authenticated) {
    return new Response('Authentication required.', {
      status: 401,
      headers: { 'WWW-Authenticate': 'Basic realm="Demo", charset="UTF-8"' }
    });
  }

  return resolve(event);
};
