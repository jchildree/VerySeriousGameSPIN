# Wiki Schema

Schema for the VerySeriousGameSPIN LLM wiki. The LLM reads this before any wiki operation.

## Layers

- `raw/` -- human-curated source documents. LLM reads, never modifies.
- `wiki/` -- LLM-generated pages. LLM owns.
- This file -- the schema. Co-evolved by human and LLM.

## Directory structure

```text
wiki/
  raw/          Raw source documents (human drops here; LLM reads only)
  wiki/
    index.md    Content catalog -- read first on every query
    log.md      Append-only chronological operation record
    entities/   Pages for named entities (people, places, orgs)
    concepts/   Pages for ideas and themes
    sources/    One summary page per ingested source
```

## Naming conventions

- Title Case filenames, `.md` extension
- `[[wikilinks]]` for all cross-references
- One H1 per page (the title)

## Page formats

- Source page (`sources/`): summary, key takeaways, links to entities/concepts it touches
- Entity page (`entities/`): what it is, claims about it with source citations, related links
- Concept page (`concepts/`): definition, how it appears across sources, contradictions flagged

## Ingest workflow

1. Read the source in `raw/`
2. Discuss key takeaways with the human
3. Write a summary page in `wiki/sources/`
4. Update `index.md`
5. Update relevant entity and concept pages
6. Append an entry to `log.md`: `## [YYYY-MM-DD] ingest | <title>`

## Cross-references to maintain

- Every source page links to the entities and concepts it mentions
- Every entity/concept page links back to its source pages
- `index.md` lists every page with a one-line summary

## Lint checklist

- Contradictions between pages
- Stale claims superseded by newer sources
- Orphan pages with no inbound links
- Missing cross-references
- Data gaps fillable by web search
