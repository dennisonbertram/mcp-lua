#!/bin/bash

# Test script for MCP server using stdio protocol
# This simulates what an MCP client would send

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}Testing MCP Server via STDIO Protocol${NC}"
echo "======================================="

# Function to send a request and show response
test_request() {
    local name="$1"
    local request="$2"
    
    echo -e "\n${GREEN}Test: $name${NC}"
    echo "Request: $request"
    echo "Response:"
    echo "$request" | lua demo_mcp_server.lua 2>/dev/null
    echo ""
}

# Test 1: Initialize
test_request "Initialize" '{"jsonrpc":"2.0","method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"test-client","version":"1.0.0"}},"id":1}'

# Test 2: List Tools
test_request "List Tools" '{"jsonrpc":"2.0","method":"tools/list","params":{},"id":2}'

# Test 3: Call Add Tool
test_request "Call Add Tool (5 + 3)" '{"jsonrpc":"2.0","method":"tools/call","params":{"name":"add","arguments":{"a":5,"b":3}},"id":3}'

# Test 4: Call Echo Tool
test_request "Call Echo Tool" '{"jsonrpc":"2.0","method":"tools/call","params":{"name":"echo","arguments":{"message":"Hello MCP!"}},"id":4}'

# Test 5: Call Get Time Tool
test_request "Get Current Time" '{"jsonrpc":"2.0","method":"tools/call","params":{"name":"get_time","arguments":{}},"id":5}'

# Test 6: List Resources
test_request "List Resources" '{"jsonrpc":"2.0","method":"resources/list","params":{},"id":6}'

# Test 7: Read Resource
test_request "Read Welcome Resource" '{"jsonrpc":"2.0","method":"resources/read","params":{"uri":"demo://welcome"},"id":7}'

# Test 8: List Prompts
test_request "List Prompts" '{"jsonrpc":"2.0","method":"prompts/list","params":{},"id":8}'

# Test 9: Get Prompt
test_request "Get Greeting Prompt" '{"jsonrpc":"2.0","method":"prompts/get","params":{"name":"greeting","arguments":{"name":"Alice"}},"id":9}'

echo -e "${BLUE}Testing complete!${NC}"