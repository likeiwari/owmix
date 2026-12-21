export function displayError(error: unknown): string {
  const message = error instanceof Error ? error.message :
    typeof error === 'object' && error !== null && 'message' in error ?
      String((error as {message: unknown}).message) : String(error ?? '');
  if (!message) return 'The request failed. Please try again.';
  if (/[\u0400-\u04ff]/.test(message)) {
    return 'The server rejected this action. Check the current phase and your access, then try again.';
  }
  return message;
}
