import { error, fail, redirect } from '@sveltejs/kit';
import type { Actions, PageServerLoad } from './$types';
import { backendFetch } from '#lib/server/backend';

type Message = {
  id: string;
  text: string;
  created_at: string;
};

export const load: PageServerLoad = async () => {
  const response = await backendFetch('/messages');
  if (!response.ok) {
    error(502, 'Unable to load messages.');
  }

  return { messages: (await response.json()) as Message[] };
};

export const actions: Actions = {
  default: async ({ request }) => {
    const data = await request.formData();
    const text = String(data.get('text') ?? '').trim();

    if (text.length < 1 || text.length > 280) {
      return fail(400, { error: 'Messages must contain 1–280 characters.', text });
    }

    const response = await backendFetch('/messages', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ text })
    });

    if (!response.ok) {
      return fail(502, { error: 'Unable to save the message right now.', text });
    }

    redirect(303, '/');
  }
};
