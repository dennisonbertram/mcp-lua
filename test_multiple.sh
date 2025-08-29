#!/bin/bash

# Test multiple MCP requests in a single session

{
    echo '{"jsonrpc":"2.0","method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"test-client","version":"1.0.0"}},"id":1}'
    echo '{"jsonrpc":"2.0","method":"tools/list","params":{},"id":2}'
    echo '{"jsonrpc":"2.0","method":"tools/call","params":{"name":"add","arguments":{"a":5,"b":3}},"id":3}'
    echo '{"jsonrpc":"2.0","method":"tools/call","params":{"name":"echo","arguments":{"message":"Hello MCP!"}},"id":4}'
    echo '{"jsonrpc":"2.0","method":"resources/list","params":{},"id":5}'
    echo '{"jsonrpc":"2.0","method":"resources/read","params":{"uri":"demo://welcome"},"id":6}'
} | lua demo_mcp_server.lua 2>/dev/null | jq -c .