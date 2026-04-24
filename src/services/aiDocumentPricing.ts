/**
 * Shared MRU pricing for document-heavy AI (résumés cours, correction d'exercices).
 * Règle: max(pages×0.04, mots/1000×0.08), ceil, min 1, plafond 2 MRU si ≤50 pages.
 */

export function estimateAiSummaryPriceMru(params: {
  pageCount: number | null;
  wordCount: number;
}): { priceMru: number; basis: 'pages' | 'words' | 'fallback' } {
  const { pageCount, wordCount } = params;

  const perPageMru = 0.04;
  const per1kWordsMru = 0.08;

  const pagesPrice = typeof pageCount === 'number' && pageCount > 0 ? pageCount * perPageMru : null;
  const wordsPrice = wordCount > 0 ? (wordCount / 1000) * per1kWordsMru : null;

  const raw =
    pagesPrice == null && wordsPrice == null
      ? 1
      : Math.max(pagesPrice ?? 0, wordsPrice ?? 0);

  let priceMru = Math.max(1, Math.ceil(raw));

  if (pageCount && pageCount <= 50) priceMru = Math.min(priceMru, 2);

  const basis: 'pages' | 'words' | 'fallback' =
    pagesPrice == null && wordsPrice == null
      ? 'fallback'
      : (pagesPrice ?? 0) >= (wordsPrice ?? 0)
        ? 'pages'
        : 'words';

  return { priceMru, basis };
}
