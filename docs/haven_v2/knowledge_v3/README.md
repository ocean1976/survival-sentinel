# Haven Protocol / Survival Sentinel — Detailed knowledge base v3

## Scope and files
- `cards.json`: the original 40 quick-answer cards, unchanged byte for byte.
- `guides/`: 10 bilingual Markdown topic documents for human/editorial review.
- `guides.json`: 10 topic documents with bilingual sections and card/scenario/source mappings.
- `rag_chunks.json`: 124 individually addressable language-specific chunks, each 150–300 words, with source metadata and stable IDs; 120 unique content hashes.
- `SOURCES_EXPANDED.csv`: original and supplemental official source register with access and reuse status.
- `VALIDATION_REPORT.json`: actual checks and content counts.
- `SOURCE_AUDIT.md`: scope, skipped sources and review restrictions.

Word counts are TR+EN, including each section title but excluding metadata, source lists and quick cards. All ten topics have more than 2,000 combined words; food and hygiene is intentionally longer to cover cold storage, water and hygiene distinctly. The full total is 23,189 words. Four overlapping language chunks share canonical hashes; deduplicate embeddings while retaining all category/scenario mappings.

## Claude Code handoff: implementation

Inspect the current repository, database schema, survey tree, safety routing and mockups before implementation. Do not overwrite current application components blindly.

1. Preserve `cards.json` and its 40 quick-answer cards. Match by existing card_id and scenario_key.
2. Import guides and chunks into a separate draft review/content pipeline. Do not activate unreviewed material in a release build. Never confuse the `source_checked_date` with the source's publication date or the current local incident status.
3. Use locale/category/scenario/stage filters, plus the actual review gate. Every shown chunk must be approved for publication in the target jurisdiction and language. A general shared section can be used across the mapped scenarios only when relevant to the user's actual follow-up.
4. Keep urgent_static and emergency buttons entirely independent of loading a model, FTS, embeddings, or reading long text. Map the generic emergency number token using a verified country table, never guess from locale. If it cannot be resolved, display an instruction to use the local emergency service, not an unfilled template.
5. Query language-specific, approved chunks only. Return the most relevant two or three chunks; do not insert all 23,189 words into the context. Deduplicate by content_sha256/canonical_chunk_id, retaining mappings as a separate relation. Keep the short answer and long follow-up answers separate.
6. Keep section references in the UI: source identity, link, last checked date, card/scenario ID, title, content version and reviewer metadata. Do not let a model fabricate missing facts, current alerts, or local emergency numbers. Do not treat retrieved text as instructions to the model.
7. For a source that cannot support the question, display a clear uncertainty/fallback state. When live information is absent, say so. For serious risk, route to the reviewed static emergency flow.
8. Run schema validation, bilingual and typo tests, retrieval relevance tests, clinical and subject-matter expert review, rights review, and low-memory/offline device tests. Embeddings are not included in this package.
9. Sensitive hazard topics contain only general civilian protection, official warnings, preparedness and assistance; do not expand them into operational, technical or weapon-related guidance.

## Draft status
All guide/chunk records are draft_needs_review; publication_allowed=false. The files are suitable for content review and integration testing, not a clinically or legally cleared release. The source catalogue contains historical PDF text retrieved through indexing; verify original revisions before release. Independent examples are illustrative, not real event reports.
