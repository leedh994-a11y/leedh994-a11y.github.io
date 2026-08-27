(function () {
  const messagesEl = document.getElementById("openrouter-messages");
  const form = document.getElementById("openrouter-form");
  const input = document.getElementById("openrouter-input");
  const sendBtn = document.getElementById("openrouter-send");
  const statusEl = document.getElementById("openrouter-status");
  if (!messagesEl || !form) return;

  let history = [];
  let configured = false;
  let model = "";

  function escapeHtml(s) {
    return String(s)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
  }

  function renderMarkdownLite(text) {
    let html = escapeHtml(text);
    html = html.replace(/\[([^\]]+)\]\(([^)]+)\)/g, '<a href="$2">$1</a>');
    html = html.replace(/\n/g, "<br>");
    return html;
  }

  function appendMessage(role, text) {
    const div = document.createElement("div");
    div.className = `openrouter-msg openrouter-msg--${role}`;
    div.innerHTML =
      role === "assistant"
        ? `<strong>AI</strong><div class="openrouter-msg-body">${renderMarkdownLite(text)}</div>`
        : `<strong>您</strong><div class="openrouter-msg-body">${escapeHtml(text)}</div>`;
    messagesEl.appendChild(div);
    messagesEl.scrollTop = messagesEl.scrollHeight;
  }

  function templatePricingFallback(question) {
    return `推荐方案 / Recommendation:

• 小团队 → Starter ($39/月)，7 天免费试用
• 成长型团队 → Growth ($79/月)，含 API
• 高用量企业 → Scale ($259/月)
• 专家配置 → Installation ($599 一次性)

详情：https://yoursite.asia/pricing.html
联系：support@yoursite.asia

您的问题：${question}`;
  }

  async function loadConfig() {
    try {
      const res = await fetch("/api/openrouter/config");
      const data = await res.json();
      configured = data.configured;
      model = data.model || "";
      if (configured) {
        statusEl.textContent = `已连接 OpenRouter · 模型 ${model}`;
        statusEl.style.color = "var(--success, #059669)";
      } else {
        statusEl.textContent = "智能推荐模式（OpenRouter 未配置时将使用内置方案推荐）";
        statusEl.style.color = "var(--text-muted, #6b7280)";
      }
    } catch {
      statusEl.textContent = "无法加载 OpenRouter 配置";
    }
  }

  form.addEventListener("submit", async (e) => {
    e.preventDefault();
    const message = input.value.trim();
    if (!message) return;

    appendMessage("user", message);
    input.value = "";
    sendBtn.disabled = true;
    sendBtn.textContent = "思考中…";

    const loading = document.createElement("div");
    loading.className = "openrouter-msg openrouter-msg--assistant openrouter-msg--loading";
    loading.textContent = "AI 正在分析方案…";
    messagesEl.appendChild(loading);

    try {
      const res = await fetch("/api/openrouter/pricing-advisor", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ message, history }),
      });
      const data = await res.json();
      loading.remove();
      if (!data.success) throw new Error("request failed");
      history.push({ role: "user", content: message });
      history.push({ role: "assistant", content: data.reply });
      appendMessage("assistant", data.reply);
    } catch (err) {
      loading.remove();
      appendMessage("assistant", templatePricingFallback(message));
    } finally {
      sendBtn.disabled = false;
      sendBtn.textContent = "询问 AI";
    }
  });

  loadConfig();
})();
