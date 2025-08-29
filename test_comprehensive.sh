#!/bin/bash

# Comprehensive test suite for the Lua MCP Demo Server

GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

PASS_COUNT=0
FAIL_COUNT=0

echo -e "${BLUE}=== Lua MCP Demo Server Test Suite ===${NC}\n"

# Function to test a single request
test_request() {
    local test_name="$1"
    local request="$2"
    local expected_field="$3"
    
    echo -n "Testing $test_name... "
    
    # Send request and capture response
    response=$(echo "$request" | lua demo_mcp_server.lua 2>/dev/null)
    
    # Check if response is valid JSON
    if echo "$response" | jq . >/dev/null 2>&1; then
        # Check if the expected field exists in the response
        if [ -n "$expected_field" ]; then
            if echo "$response" | jq -e "$expected_field" >/dev/null 2>&1; then
                echo -e "${GREEN}✓ PASS${NC}"
                ((PASS_COUNT++))
                return 0
            else
                echo -e "${RED}✗ FAIL${NC} (missing expected field: $expected_field)"
                echo "  Response: $response"
                ((FAIL_COUNT++))
                return 1
            fi
        else
            echo -e "${GREEN}✓ PASS${NC}"
            ((PASS_COUNT++))
            return 0
        fi
    else
        echo -e "${RED}✗ FAIL${NC} (invalid JSON)"
        echo "  Response: $response"
        ((FAIL_COUNT++))
        return 1
    fi
}

# Test 1: Initialize
test_request "Initialize" \
    '{"jsonrpc":"2.0","method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"test-client","version":"1.0.0"}},"id":1}' \
    '.result.protocolVersion'

# Test 2: List Tools
test_request "List Tools" \
    '{"jsonrpc":"2.0","method":"tools/list","params":{},"id":2}' \
    '.result.tools'

# Test 3: Call Add Tool
test_request "Add Tool (5 + 3)" \
    '{"jsonrpc":"2.0","method":"tools/call","params":{"name":"add","arguments":{"a":5,"b":3}},"id":3}' \
    '.result.content[0].text'

# Test 4: Call Echo Tool
test_request "Echo Tool" \
    '{"jsonrpc":"2.0","method":"tools/call","params":{"name":"echo","arguments":{"message":"Hello MCP!"}},"id":4}' \
    '.result.content[0].text'

# Test 5: Call Get Time Tool
test_request "Get Time Tool" \
    '{"jsonrpc":"2.0","method":"tools/call","params":{"name":"get_time","arguments":{}},"id":5}' \
    '.result.content[0].text'

# Test 6: List Resources
test_request "List Resources" \
    '{"jsonrpc":"2.0","method":"resources/list","params":{},"id":6}' \
    '.result.resources'

# Test 7: Read Welcome Resource
test_request "Read Welcome Resource" \
    '{"jsonrpc":"2.0","method":"resources/read","params":{"uri":"demo://welcome"},"id":7}' \
    '.result.contents[0].text'

# Test 8: Read Config Resource
test_request "Read Config Resource" \
    '{"jsonrpc":"2.0","method":"resources/read","params":{"uri":"demo://config"},"id":8}' \
    '.result.contents[0].text'

# Test 9: List Prompts
test_request "List Prompts" \
    '{"jsonrpc":"2.0","method":"prompts/list","params":{},"id":9}' \
    '.result.prompts'

# Test 10: Get Greeting Prompt
test_request "Get Greeting Prompt" \
    '{"jsonrpc":"2.0","method":"prompts/get","params":{"name":"greeting","arguments":{"name":"Alice"}},"id":10}' \
    '.result.messages[0].content.text'

# Test 11: Invalid Method (Error Handling)
test_request "Invalid Method (Error)" \
    '{"jsonrpc":"2.0","method":"invalid/method","params":{},"id":11}' \
    '.error.code'

# Test 12: Invalid Tool (Error Handling)
test_request "Invalid Tool (Error)" \
    '{"jsonrpc":"2.0","method":"tools/call","params":{"name":"nonexistent","arguments":{}},"id":12}' \
    '.error.code'

# Test 13: Invalid Resource (Error Handling)
test_request "Invalid Resource (Error)" \
    '{"jsonrpc":"2.0","method":"resources/read","params":{"uri":"demo://invalid"},"id":13}' \
    '.error.code'

# Test 14: Invalid Prompt (Error Handling)
test_request "Invalid Prompt (Error)" \
    '{"jsonrpc":"2.0","method":"prompts/get","params":{"name":"invalid","arguments":{}},"id":14}' \
    '.error.code'

# Print summary
echo ""
echo -e "${BLUE}=== Test Summary ===${NC}"
echo -e "Total Tests: $((PASS_COUNT + FAIL_COUNT))"
echo -e "${GREEN}Passed: $PASS_COUNT${NC}"
echo -e "${RED}Failed: $FAIL_COUNT${NC}"

if [ $FAIL_COUNT -eq 0 ]; then
    echo -e "\n${GREEN}All tests passed! 🎉${NC}"
    exit 0
else
    echo -e "\n${RED}Some tests failed. Please review the errors above.${NC}"
    exit 1
fi