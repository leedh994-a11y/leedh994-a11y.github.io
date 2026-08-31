#!/usr/bin/env node
/**
 * Test Sitp GPT MCP server (Streamable HTTP).
 * Usage: node scripts/test-mcp-client.mjs [origin]
 * Example: node scripts/test-mcp-client.mjs http://localhost:3456
 *          node scripts/test-mcp-client.mjs https://yoursite.asia
 */
import { Client, StreamableHTTPClientTransport } from "@modelcontextprotocol/client";

const origin =
  process.argv.slice(2).find((argument) => argument !== "--") || "http://127.0.0.1:3456";

async function main() {
  const client = new Client({
    name: "sitp-gpt-mcp-test-client",
    version: "1.0.0",
  });
  const endpoint = new URL("/mcp", `${origin.replace(/\/$/, "")}/`);
  const transport = new StreamableHTTPClientTransport(endpoint);

  console.log("Connecting to", endpoint.toString());
  await client.connect(transport);

  console.log("Connected", client.getServerCapabilities());

  const { tools } = await client.listTools();
  console.log(
    "Tools",
    tools.map((t) => t.name)
  );

  const echo = await client.callTool({
    name: "echo",
    arguments: { message: "Hello from Sitp GPT MCP client" },
  });
  console.log("Echo result", echo);

  const list = await client.callTool({ name: "sitp_list_tools", arguments: {} });
  console.log("List tools", list.content?.[0]?.text?.slice(0, 200));

  await client.close();
  console.log("Done.");
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
