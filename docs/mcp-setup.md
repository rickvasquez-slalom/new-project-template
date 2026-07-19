# MCP Server Configuration

## Current Status

This project has no MCP server integrations configured at this time. The `.mcp.json` file exists as a placeholder for future additions.

## Adding MCP Servers

To add a Model Context Protocol (MCP) server to this project, edit `.mcp.json` in the project root and add an entry under the `mcpServers` object. For example:

```json
{
  "mcpServers": {
    "github": {
      "type": "http",
      "url": "https://api.githubcopilot.com/mcp/"
    },
    "filesystem": {
      "type": "stdio",
      "command": "npx",
      "args": ["@modelcontextprotocol/server-filesystem", "/path/to/project"]
    }
  }
}
```

Each server entry requires:
- A key (e.g., `"github"`, `"filesystem"`) identifying the server
- A `type` field (typically `"http"` or `"stdio"`)
- Protocol-specific configuration (e.g., `url` for HTTP, `command` and `args` for stdio)

## Finding MCP Servers

Browse public MCP server implementations at:
- [modelcontextprotocol.io](https://modelcontextprotocol.io) — Official Model Context Protocol documentation and server registry
- [github.com/modelcontextprotocol/servers](https://github.com/modelcontextprotocol/servers) — Official reference implementations

## Common Use Cases

- **GitHub integration**: Track issues, pull requests, and repository workflows
- **Filesystem access**: Heavy local file scripting and project navigation
- **Database clients**: Direct SQL query execution
- **External APIs**: Integration with third-party services

Choose servers based on your project's specific workflow needs.
