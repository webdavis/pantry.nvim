<script>
  let { items, ready, promise } = $props();
</script>

<style>
  article { display: block; }
</style>

<main>
  {#snippet catalog(entries)}
    {#if ready}
      {#each entries as entry}
        {#key entry.id}
          <article>
            Catalog:
            {entry.title}
          </article>
        {/key}
      {/each}
    {:else if entries.length}
      Waiting for catalog.
    {:else}
      No entries.
    {/if}
  {/snippet}
  {@render catalog(items)}
  {#await promise}
    Loading.
  {:then value}
    {value}
  {:catch error}
    {error.message}
  {/await}
</main>
