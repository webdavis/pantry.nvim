= Field Guide

== Catalog

=== Entries <entries>

#let render = entries => {
  for entry in entries {
    if entry.visible {
      entry.title
    }
  }
}

#while false {
  none
}

- First entry
  with a note.

/ Catalog: A list of entries.
  See the field guide.

```text
Title: Field Guide
```

$
  x + y = z
$

#let summary(entry) = {
  figure[
    #entry.title
  ]
}
