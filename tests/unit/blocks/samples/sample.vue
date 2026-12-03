<template>
  <main>
    <article v-if="ready">
      <p>
        {{
          ready ? 'Catalog' : 'Loading'
        }}
      </p>
    </article>
  </main>
</template>

<script setup>
const ready = true;
</script>

<style scoped>
main { display: block; }
</style>
