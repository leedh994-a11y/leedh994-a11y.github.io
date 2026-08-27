import { PLANS } from "./plans.js";

const PRICING_SUMMARY = `Sitp GPT 套餐 / Plans:
• Free 免费版 ($0) — 60+ 免费工具，10 次 AI 客服测试
• Starter ($${PLANS.starter.monthly}/月) — 小团队，7 天免费试用
• Growth ($${PLANS.growth.monthly}/月) — 最受欢迎，API 接入，更高消息量
• Scale ($${PLANS.scale.monthly}/月) — 大规模企业用量
• Installation 安装服务 ($${PLANS.installation.onetime} 一次性) — 专家配置、FAQ 调优、工作流优化`;

function matches(text, patterns) {
  const q = text.toLowerCase();
  return patterns.some((p) => q.includes(p));
}

/** Offline assistant reply when OpenRouter is unavailable or out of credits. */
export function templateAssistantReply(message) {
  const q = (message || "").trim();
  const lower = q.toLowerCase();

  if (matches(lower, ["which plan", "right plan", "pricing", "price", "套餐", "哪个方案", "适合我", "多少钱", "how much"])) {
    return `${PRICING_SUMMARY}

**推荐 / Recommendation:**
• 个人或小团队试用 → **Starter** ($${PLANS.starter.monthly}/mo)，7 天免费试用
• 成长型团队、需要 API → **Growth** ($${PLANS.growth.monthly}/mo)
• 高消息量企业 → **Scale** ($${PLANS.scale.monthly}/mo)
• 需要专家上门配置 → **Installation** ($${PLANS.installation.onetime} 一次性)

查看详情：https://yoursite.asia/pricing.html
联系客服：support@yoursite.asia`;
  }

  if (matches(lower, ["what is sitp", "sitp gpt", "什么是", "介绍", "who are you"])) {
    return `Sitp GPT is an AI customer support platform with **60+ free SaaS tools** — sitemap SEO, content converters, AI copy generators, FAQ builders, and chatbot plans.

Sitp GPT 是 AI 客服平台，提供 **60+ 免费 SaaS 工具**（站点地图、内容转换、AI 文案、FAQ 生成等）以及订阅套餐。

• 免费试用工具：https://yoursite.asia/tools
• 定价方案：https://yoursite.asia/pricing.html
• 联系：support@yoursite.asia`;
  }

  if (matches(lower, ["contact", "support", "email", "联系", "客服", "help"])) {
    return `You can reach us at **support@yoursite.asia** or on X @XZZ13340061411.

您可以通过 **support@yoursite.asia** 或 X @XZZ13340061411 联系我们。

Book a demo on our homepage or visit https://yoursite.asia/pricing.html for plans.`;
  }

  if (matches(lower, ["tool", "sitemap", "faq", "convert", "工具", "站点地图"])) {
    return `Browse **60+ free tools** at https://yoursite.asia/tools — including:
• Sitemap checker & generator
• HTML/PDF/DOCX to Markdown converters
• AI FAQ generator, prompt generator, reply generator
• Website & document AI chat

浏览 **60+ 免费工具**：https://yoursite.asia/tools`;
  }

  if (matches(lower, ["trial", "free", "试用", "免费"])) {
    return `Yes! Start with our **Free plan** — 10 AI support tests, 1 knowledge base, 100 pages training, plus all 60+ free tools. No credit card required for tools.

可以！**免费版**含 10 次 AI 客服测试 + 全部 60+ 工具。Starter 套餐还有 7 天免费试用。

Start here: https://yoursite.asia/pricing.html`;
  }

  return `Thanks for your question about Sitp GPT!

${PRICING_SUMMARY}

• All tools: https://yoursite.asia/tools
• Pricing: https://yoursite.asia/pricing.html
• Support: support@yoursite.asia

Regarding your question: ${q}`;
}

/** Offline pricing advisor when OpenRouter is unavailable. */
export function templatePricingAdvisor(message) {
  const q = (message || "").trim();
  const lower = q.toLowerCase();

  if (matches(lower, ["small team", "startup", "小团队", "初创", "个人"])) {
    return `For a small team, we recommend **Starter ($${PLANS.starter.monthly}/mo)** with a **7-day free trial** — enough for early customer support and tool access.

小团队推荐 **Starter（$${PLANS.starter.monthly}/月）**，含 7 天免费试用。

If you expect >2,000 messages/month, consider **Growth ($${PLANS.growth.monthly}/mo)**.`;
  }

  if (matches(lower, ["enterprise", "large", "high volume", "企业", "大量", "规模"])) {
    return `For high-volume teams, **Scale ($${PLANS.scale.monthly}/mo)** is built for enterprise messaging. Need hands-on setup? Add **Installation ($${PLANS.installation.onetime} one-time)** for white-glove onboarding.

高用量团队选 **Scale（$${PLANS.scale.monthly}/月）**。需要专家配置可加 **安装服务（$${PLANS.installation.onetime} 一次性）**。`;
  }

  return `Based on your question, here's our recommendation:

${PRICING_SUMMARY}

**Most teams start with Growth ($${PLANS.growth.monthly}/mo)** for API access and higher limits. Smaller teams can try **Starter ($${PLANS.starter.monthly}/mo)** with a 7-day trial.

大多数团队选 **Growth（$${PLANS.growth.monthly}/月）**；小团队可试 **Starter（$${PLANS.starter.monthly}/月）**。

Your question: ${q}`;
}
