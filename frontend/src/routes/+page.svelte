<script lang="ts">
  export let data: {
    messages: Array<{ id: string; text: string; created_at: string }>;
  };
  export let form: { error?: string; text?: string } | null;

  const formatDate = (value: string) =>
    new Intl.DateTimeFormat('en', { dateStyle: 'medium', timeStyle: 'short' }).format(new Date(value));
</script>

<svelte:head>
  <title>Some Website · Message Board</title>
</svelte:head>

<main>
  <header>
    <p class="eyebrow">Svelte + FastAPI + Firestore</p>
    <h1>Shared demo board</h1>
    <p class="intro">Anyone with the demo login can read and add messages. Records expire after seven days.</p>
  </header>

  <form method="POST">
    <label for="text">Your message</label>
    <textarea
      id="text"
      name="text"
      maxlength="280"
      rows="4"
      required
      placeholder="Hello from the demo…"
      value={form?.text ?? ''}
    ></textarea>
    <div class="form-footer">
      <span>Maximum 280 characters</span>
      <button type="submit">Post message</button>
    </div>
    {#if form?.error}<p class="error" role="alert">{form.error}</p>{/if}
  </form>

  <section aria-labelledby="messages-heading">
    <h2 id="messages-heading">Latest messages</h2>
    {#if data.messages.length === 0}
      <p class="empty">No messages yet.</p>
    {:else}
      <ul>
        {#each data.messages as message (message.id)}
          <li>
            <p>{message.text}</p>
            <time datetime={message.created_at}>{formatDate(message.created_at)}</time>
          </li>
        {/each}
      </ul>
    {/if}
  </section>
</main>

<style>
  :global(*) { box-sizing: border-box; }
  :global(body) {
    margin: 0;
    color: #18221d;
    background: #eef2e9;
    font-family: "Avenir Next", Avenir, "Century Gothic", Futura, sans-serif;
  }
  main { width: min(720px, calc(100% - 2rem)); margin: 4rem auto; }
  header { margin-bottom: 2rem; }
  h1 { margin: 0; font-size: clamp(2.3rem, 8vw, 4.8rem); line-height: 0.95; letter-spacing: -0.06em; }
  h2 { margin: 2.5rem 0 1rem; }
  .eyebrow { color: #446052; font-weight: 700; text-transform: uppercase; letter-spacing: 0.12em; }
  .intro, .empty { color: #526158; font-size: 1.05rem; }
  form, li {
    border: 1px solid #c8d0c4;
    border-radius: 0.9rem;
    background: #fff;
    box-shadow: 0 0.5rem 1.8rem rgb(45 63 53 / 8%);
  }
  form { padding: 1.25rem; }
  label { display: block; margin-bottom: 0.5rem; font-weight: 700; }
  textarea {
    width: 100%;
    resize: vertical;
    border: 1px solid #aab5a8;
    border-radius: 0.6rem;
    padding: 0.8rem;
    color: inherit;
    font: inherit;
  }
  textarea:focus { outline: 3px solid #9ed7b2; border-color: #28734a; }
  .form-footer { display: flex; align-items: center; justify-content: space-between; gap: 1rem; margin-top: 0.75rem; }
  .form-footer span { color: #66736b; font-size: 0.9rem; }
  button { border: 0; border-radius: 999px; padding: 0.7rem 1.1rem; color: #fff; background: #1f6140; font: inherit; font-weight: 700; cursor: pointer; }
  button:hover { background: #174a31; }
  button:focus-visible { outline: 3px solid #9ed7b2; outline-offset: 2px; }
  .error { margin-bottom: 0; color: #9b241f; font-weight: 700; }
  ul { display: grid; gap: 0.75rem; margin: 0; padding: 0; list-style: none; }
  li { padding: 1rem 1.2rem; }
  li p { margin: 0 0 0.65rem; white-space: pre-wrap; overflow-wrap: anywhere; }
  time { color: #68756d; font-size: 0.85rem; }
  @media (max-width: 520px) {
    main { margin: 2rem auto; }
    .form-footer { align-items: stretch; flex-direction: column; }
    button { width: 100%; }
  }
</style>
