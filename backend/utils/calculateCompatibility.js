export const calculateOutfitScore = (embeddings) => {
  if (!embeddings || embeddings.length === 0) return 0;

  // Simple baseline: average cosine similarity between embeddings
  const dot = (a, b) => a.reduce((sum, v, i) => sum + v * b[i], 0);
  const norm = (a) => Math.sqrt(dot(a, a));

  let total = 0, count = 0;
  for (let i = 0; i < embeddings.length; i++) {
    for (let j = i + 1; j < embeddings.length; j++) {
      const sim = dot(embeddings[i], embeddings[j]) / (norm(embeddings[i]) * norm(embeddings[j]));
      total += sim;
      count++;
    }
  }
  return total / count;
};
