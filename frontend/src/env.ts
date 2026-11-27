import { defineEnvVars } from '@sveltejs/kit/env';

export const variables = defineEnvVars({
  BACKEND_URL: {
    schema: (value) => value
  },
  BASIC_AUTH_CREDENTIALS: {
    schema: (value) => value
  }
});
