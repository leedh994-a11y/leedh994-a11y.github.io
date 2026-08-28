const OPENROUTER_URL = "https://openrouter.ai/api/v1/chat/completions";

export function isAiEnabled() {
  return Boolean(process.env.OPENROUTER_API_KEY?.trim());
}

export function getModels() {
  return {
    default: process.env.OPENROUTER_MODEL || "deepseek/deepseek-chat",
    advisor: process.env.OPENROUTER_ADVISOR_MODEL || process.env.OPENROUTER_MODEL || "deepseek/deepseek-chat",
  };
}

function logOpenRouterIssue(status, message) {
  console.warn(`[openrouter] ${status || "error"}: ${message}`);
}

/** Never throws — returns null content on billing/network/API errors so callers can use offline fallbacks. */
export async function chatCompletion({ model, messages, maxTokens = 1024, temperature = 0.7 }) {
  const key = process.env.OPENROUTER_API_KEY?.trim();
  if (!key) {
    return { content: null, ai: false };
  }

  try {
    const res = await fetch(OPENROUTER_URL, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${key}`,
        "Content-Type": "application/json",
        "HTTP-Referer": process.env.OPENROUTER_SITE_URL || "https://yoursite.asia",
        "X-Title": process.env.OPENROUTER_SITE_NAME || "Sitp GPT",
      },
      body: JSON.stringify({
        model,
        messages,
        max_tokens: maxTokens,
        temperature,
      }),
    });

    const data = await res.json().catch(() => ({}));
    if (!res.ok) {
      const err = data?.error?.message || data?.message || `OpenRouter error ${res.status}`;
      logOpenRouterIssue(res.status, err);
      return { content: null, ai: false, error: err };
    }

    const content = data.choices?.[0]?.message?.content?.trim() || "";
    if (!content) {
      return { content: null, ai: false };
    }
    return { content, ai: true, model };
  } catch (err) {
    logOpenRouterIssue("network", err.message);
    return { content: null, ai: false, error: err.message };
  }
}
