import { createMcpHandler } from "mcp-handler";
import { z } from "zod";
import { chatCompletion, getModels, isAiEnabled } from "./openrouter.js";
import { templateAssistantReply } from "./ai-fallbacks.js";

const SITE =
  process.env.PUBLIC_URL ||
  (process.env.VERCEL_URL ? `https://${process.env.VERCEL_URL}` : "https://yoursite.asia");

const TOOL_SLUGS = [
  "ai-prompt-generator",
  "ai-blog-title-generator",
  "ai-faq-generator",
  "sitemap-checker",
  "convert-json-to-markdown",
  "ai-chat-with-your-website-data",
  "ai-subscription-pricing-advisor",
  "prd-generator",
];

export const mcpHandler = createMcpHandler(
  (server) => {
    server.registerTool(
      "echo",
      {
        title: "Echo",
        description: "Echo a message (connectivity test).",
        inputSchema: z.object({ message: z.string().min(1).max(500) }),
      },
      async ({ message }) => ({
        content: [{ type: "text", text: `Sitp GPT MCP echo: ${message}` }],
      })
    );

    server.registerTool(
      "sitp_assistant",
      {
        title: "Sitp GPT Assistant",
        description: "Ask the Sitp GPT AI assistant about tools, pricing, and setup.",
        inputSchema: z.object({
          message: z.string().min(1).max(4000).describe("User question"),
        }),
      },
      async ({ message }) => {
        const system =
          "You are Sitp GPT MCP assistant for yoursite.asia. Answer briefly about tools, pricing, and setup.";
        const { content, ai } = await chatCompletion({
          model: getModels().default,
          messages: [
            { role: "system", content: system },
            { role: "user", content: message },
          ],
          maxTokens: 800,
        });
        const text = content || templateAssistantReply(message);
        return {
          content: [
            {
              type: "text",
              text: JSON.stringify({ reply: text, ai: Boolean(ai && content), site: SITE }, null, 2),
            },
          ],
        };
      }
    );

    server.registerTool(
      "sitp_list_tools",
      {
        title: "List Sitp GPT tools",
        description: "List featured free AI/SaaS tools on Sitp GPT.",
        inputSchema: z.object({}).optional(),
      },
      async () => ({
        content: [
          {
            type: "text",
            text: JSON.stringify(
              {
                site: SITE,
                tools: TOOL_SLUGS.map((id) => ({
                  id,
                  url: `${SITE}/tools/${id}`,
                })),
                total: "60+ tools at /tools",
              },
              null,
              2
            ),
          },
        ],
      })
    );

    server.registerResource(
      "sitp-site-info",
      `${SITE}/`,
      {
        title: "Sitp GPT site",
        description: "Marketing site and tool catalog for Sitp GPT.",
        mimeType: "application/json",
      },
      async () => ({
        contents: [
          {
            uri: `${SITE}/`,
            mimeType: "application/json",
            text: JSON.stringify(
              {
                name: "Sitp GPT",
                url: SITE,
                mcp: `${SITE}/mcp`,
                tools: `${SITE}/tools`,
                pricing: `${SITE}/pricing.html`,
                aiEnabled: isAiEnabled(),
              },
              null,
              2
            ),
          },
        ],
      })
    );

    server.registerPrompt(
      "sitp-pricing-help",
      {
        title: "Sitp GPT pricing help",
        description: "Prompt template for pricing questions.",
        argsSchema: z.object({
          teamSize: z.string().optional(),
        }),
      },
      async ({ teamSize }) => ({
        messages: [
          {
            role: "user",
            content: {
              type: "text",
              text: `Recommend a Sitp GPT plan for team size: ${teamSize || "small startup"}. Plans: Starter $39/mo, Growth $79/mo, Scale $259/mo.`,
            },
          },
        ],
      })
    );
  },
  {
    serverInfo: { name: "sitp-gpt", version: "1.0.0" },
  }
);

export function getMcpPublicInfo() {
  const base = SITE.replace(/\/$/, "");
  return {
    name: "Sitp GPT MCP",
    version: "1.0.0",
    transport: "streamable-http",
    endpoint: `${base}/mcp`,
    alternateEndpoint: `${base}/api/mcp`,
    cursorConfig: {
      "sitp-gpt": { url: `${base}/mcp` },
    },
    tools: ["echo", "sitp_assistant", "sitp_list_tools"],
    aiEnabled: isAiEnabled(),
  };
}
