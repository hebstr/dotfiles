export function letterPieces(word) {
  if (/[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF]/.test(word)) return [word];
  return Array.from(new Intl.Segmenter(undefined, { granularity: "grapheme" }).segment(word), (piece) => piece.segment);
}
