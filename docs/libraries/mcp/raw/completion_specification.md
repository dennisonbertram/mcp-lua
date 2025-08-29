# MCP Completion Feature - Complete Technical Specification

## 1. What is the Completion Feature in MCP and How Does It Work?

### Overview
The Model Context Protocol (MCP) completion feature provides **standardized argument autocompletion for prompts and resource URIs**. This feature enables rich, IDE-like user experiences with contextual suggestions as users type arguments for prompts and resources.

### Core Workflow
1. **User Types**: User begins typing an argument value for a prompt or resource
2. **Client Request**: Client sends `completion/complete` request to server
3. **Server Processing**: Server analyzes partial input and context to generate suggestions
4. **Response**: Server returns up to 100 relevant suggestions
5. **User Selection**: User selects from suggestions or continues typing

### Key Benefits
- **Enhanced UX**: IDE-like autocompletion for MCP interactions
- **Context Awareness**: Suggestions adapt based on previously entered arguments
- **Efficiency**: Reduces typing and errors in argument entry
- **Discoverability**: Helps users discover available options

### Completion Types
- **Prompt Argument Completion**: Autocompletion for prompt parameters
- **Resource URI Completion**: Autocompletion for resource identifiers
- **Context-Aware Completion**: Suggestions that change based on other arguments

## 2. Message Structures for Completion Requests and Responses

### Server Capability Declaration
Servers must declare completion capability during initialization:

```json
{
  "method": "initialize",
  "result": {
    "capabilities": {
      "completions": {}
    }
  }
}
```

### Completion Request Structure
```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "method": "completion/complete",
  "params": {
    "ref": {
      "type": "ref/prompt|ref/resource",
      "name": "prompt_name_or_resource_uri"
    },
    "argument": {
      "name": "argument_name",
      "value": "partial_input_value"
    },
    "context": {
      "arguments": {
        "previous_arg1": "value1",
        "previous_arg2": "value2"
      }
    }
  }
}
```

### Completion Response Structure
```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "result": {
    "completion": {
      "values": [
        "suggestion1",
        "suggestion2",
        "suggestion3"
      ],
      "total": 25,
      "hasMore": true
    }
  }
}
```

### Error Response Structure
```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "error": {
    "code": -32603,
    "message": "Completion failed",
    "data": {
      "reason": "invalid_reference|rate_limit_exceeded|internal_error"
    }
  }
}
```

## 3. Required Parameters for completion/complete Calls

### Mandatory Parameters

#### `ref` (Required)
Specifies what is being completed:
```json
{
  "type": "ref/prompt|ref/resource",
  "name": "string"
}
```

**Reference Types:**
- **`ref/prompt`**: References a prompt by name
- **`ref/resource`**: References a resource URI

#### `argument` (Required)
Specifies the argument being completed:
```json
{
  "name": "argument_name",
  "value": "partial_value"
}
```
- **`name`**: The name of the argument being completed
- **`value`**: The partial value user has typed (can be empty string)

### Optional Parameters

#### `context` (Optional)
Provides context from previously entered arguments:
```json
{
  "arguments": {
    "arg1": "value1",
    "arg2": "value2"
  }
}
```

### Parameter Validation Requirements
- **`ref.type`**: Must be exactly `"ref/prompt"` or `"ref/resource"`
- **`ref.name`**: Must be non-empty string referring to existing prompt/resource
- **`argument.name`**: Must be non-empty string
- **`argument.value`**: Can be empty string (user hasn't typed anything yet)
- **`context.arguments`**: Optional key-value pairs of previous arguments

## 4. How Argument Completion Works for Tools and Prompts

### Prompt Argument Completion

Prompt arguments can be made completable using the `completable()` function:

#### Simple Completion Example
```typescript
import { z } from "zod";
import { completable } from "@modelcontextprotocol/sdk";

// Simple string completion with predefined options
const departmentArg = completable(z.string(), (value) => {
  return ["engineering", "sales", "marketing", "support"]
    .filter(dept => dept.toLowerCase().startsWith(value.toLowerCase()));
});
```

#### Context-Aware Completion Example
```typescript
// Name completion that changes based on selected department
const nameArg = completable(z.string(), (value, context) => {
  const department = context?.arguments?.["department"];
  
  const namesByDepartment = {
    "engineering": ["Alice", "Bob", "Charlie", "Diana"],
    "sales": ["Eve", "Frank", "Grace", "Henry"],
    "marketing": ["Ivy", "Jack", "Kelly", "Liam"],
    "support": ["Maya", "Noah", "Olivia", "Paul"]
  };
  
  const names = namesByDepartment[department] || [];
  return names.filter(name => 
    name.toLowerCase().startsWith(value.toLowerCase())
  );
});
```

#### Complete Prompt Definition
```typescript
const teamGreetingPrompt = {
  name: "team_greeting",
  description: "Generate a greeting for team members",
  arguments: {
    department: completable(z.string(), (value) => {
      return ["engineering", "sales", "marketing", "support"]
        .filter(d => d.startsWith(value));
    }),
    name: completable(z.string(), (value, context) => {
      const dept = context?.arguments?.["department"];
      // Return names based on department selection
      return getNamesForDepartment(dept)
        .filter(n => n.startsWith(value));
    }),
    occasion: completable(z.string(), (value) => {
      return ["birthday", "work_anniversary", "promotion", "welcome"]
        .filter(o => o.includes(value));
    })
  }
};
```

### Resource URI Completion

Resource URIs can also support completion for dynamic resource discovery:

```typescript
// Example: File system resource with path completion
const fileResource = {
  uri: "file://",
  completion: (partialUri) => {
    const path = partialUri.replace("file://", "");
    const directory = path.substring(0, path.lastIndexOf("/"));
    const filename = path.substring(path.lastIndexOf("/") + 1);
    
    // Return matching files and directories
    return getDirectoryContents(directory)
      .filter(item => item.startsWith(filename))
      .map(item => `file://${directory}/${item}`);
  }
};
```

### Tool Integration

While tools themselves don't directly use completion, they can leverage completed prompt arguments:

```typescript
server.setRequestHandler(tools.call, async (request) => {
  if (request.params.name === "generate_team_greeting") {
    const { department, name, occasion } = request.params.arguments;
    
    // Use the completed arguments to generate personalized greeting
    const greeting = await generateGreeting(department, name, occasion);
    
    return {
      content: [{
        type: "text",
        text: greeting
      }]
    };
  }
});
```

## 5. Implementation Examples

### Python SDK Implementation

#### Server-Side Completion Handler
```python
from mcp import types
from mcp.server import Server

app = Server("completion-example")

@app.completion_handler()
async def handle_completion(
    ref: types.CompletionReference,
    argument: types.CompletionArgument,
    context: types.CompletionContext = None
) -> types.CompletionResult:
    
    if ref.type == "ref/prompt" and ref.name == "file_search":
        if argument.name == "file_type":
            # Simple file type completion
            file_types = ["pdf", "docx", "txt", "md", "json", "xml"]
            matches = [
                ft for ft in file_types 
                if ft.startswith(argument.value.lower())
            ]
            return types.CompletionResult(
                values=matches[:100],
                total=len(matches),
                hasMore=False
            )
            
        elif argument.name == "directory":
            # Directory path completion with context
            import os
            base_path = context.arguments.get("base_path", "/")
            partial_path = argument.value
            
            try:
                full_path = os.path.join(base_path, partial_path)
                directory = os.path.dirname(full_path)
                prefix = os.path.basename(full_path)
                
                if os.path.exists(directory):
                    entries = os.listdir(directory)
                    matches = [
                        entry for entry in entries 
                        if entry.startswith(prefix) and 
                        os.path.isdir(os.path.join(directory, entry))
                    ]
                    
                    return types.CompletionResult(
                        values=matches[:100],
                        total=len(matches),
                        hasMore=len(matches) > 100
                    )
            except (OSError, PermissionError):
                pass
                
            return types.CompletionResult(values=[], total=0, hasMore=False)
    
    # Default: no completions available
    return types.CompletionResult(values=[], total=0, hasMore=False)
```

#### Prompt with Completable Arguments
```python
from mcp.server.models import Prompt
from typing import List, Dict, Any

@app.list_prompts()
async def handle_prompts() -> List[types.Prompt]:
    return [
        types.Prompt(
            name="file_search",
            description="Search for files with specific criteria",
            arguments=[
                types.PromptArgument(
                    name="file_type",
                    description="Type of file to search for",
                    required=True
                ),
                types.PromptArgument(
                    name="directory", 
                    description="Directory to search in",
                    required=False
                ),
                types.PromptArgument(
                    name="name_pattern",
                    description="Pattern to match in filename",
                    required=False
                )
            ]
        )
    ]
```

### TypeScript SDK Implementation

#### Complete Server with Completion Support
```typescript
import { Server } from '@modelcontextprotocol/sdk/server/index.js';
import { z } from 'zod';
import { completable } from '@modelcontextprotocol/sdk';
import * as fs from 'fs';
import * as path from 'path';

const server = new Server(
  {
    name: 'completion-demo-server',
    version: '1.0.0'
  },
  {
    capabilities: {
      completions: {},
      prompts: {}
    }
  }
);

// Define prompts with completable arguments
server.setRequestHandler('prompts/list', async () => {
  return {
    prompts: [
      {
        name: 'code_review',
        description: 'Generate code review for a file',
        arguments: {
          language: completable(z.string(), (value) => {
            const languages = [
              'javascript', 'typescript', 'python', 'java', 
              'csharp', 'cpp', 'rust', 'go', 'ruby', 'php'
            ];
            return languages.filter(lang => 
              lang.toLowerCase().includes(value.toLowerCase())
            );
          }),
          
          severity: completable(z.string(), (value, context) => {
            const language = context?.arguments?.language;
            
            // Different severity levels based on language
            const severityLevels = language === 'javascript' || language === 'typescript' ?
              ['low', 'medium', 'high', 'critical', 'typescript-specific'] :
              ['low', 'medium', 'high', 'critical'];
              
            return severityLevels.filter(level => 
              level.startsWith(value.toLowerCase())
            );
          }),
          
          file_path: completable(z.string(), (value) => {
            // File path completion
            try {
              const directory = path.dirname(value) || '.';
              const filename = path.basename(value);
              
              if (fs.existsSync(directory)) {
                const entries = fs.readdirSync(directory);
                return entries
                  .filter(entry => entry.startsWith(filename))
                  .map(entry => path.join(directory, entry))
                  .slice(0, 50); // Limit results
              }
            } catch (error) {
              // Handle permission errors gracefully
            }
            return [];
          })
        }
      }
    ]
  };
});

// Handle completion requests
server.setRequestHandler('completion/complete', async (request) => {
  const { ref, argument, context } = request.params;
  
  // Dynamic completion based on reference and argument
  if (ref.type === 'ref/prompt' && ref.name === 'code_review') {
    
    if (argument.name === 'language') {
      const languages = [
        'javascript', 'typescript', 'python', 'java',
        'csharp', 'cpp', 'rust', 'go', 'ruby', 'php'
      ];
      
      const matches = languages.filter(lang => 
        lang.toLowerCase().includes(argument.value.toLowerCase())
      );
      
      return {
        completion: {
          values: matches,
          total: matches.length,
          hasMore: false
        }
      };
    }
    
    if (argument.name === 'severity') {
      const language = context?.arguments?.language;
      const severityLevels = language === 'typescript' ?
        ['low', 'medium', 'high', 'critical', 'typescript-specific'] :
        ['low', 'medium', 'high', 'critical'];
        
      const matches = severityLevels.filter(level => 
        level.startsWith(argument.value.toLowerCase())
      );
      
      return {
        completion: {
          values: matches,
          total: matches.length,
          hasMore: false
        }
      };
    }
    
    if (argument.name === 'file_path') {
      try {
        const directory = path.dirname(argument.value) || '.';
        const filename = path.basename(argument.value);
        
        if (fs.existsSync(directory)) {
          const entries = fs.readdirSync(directory)
            .filter(entry => entry.startsWith(filename))
            .map(entry => path.join(directory, entry))
            .slice(0, 100);
            
          return {
            completion: {
              values: entries,
              total: entries.length,
              hasMore: entries.length === 100
            }
          };
        }
      } catch (error) {
        // Return empty results on error
      }
    }
  }
  
  // Default: no completions
  return {
    completion: {
      values: [],
      total: 0,
      hasMore: false
    }
  };
});

// Start the server
async function main() {
  const transport = new StdioServerTransport();
  await server.connect(transport);
  console.error("Completion demo server running");
}

main().catch(console.error);
```

#### Client-Side Completion Integration
```typescript
import { Client } from '@modelcontextprotocol/sdk/client/index.js';
import { StdioClientTransport } from '@modelcontextprotocol/sdk/client/stdio.js';

class CompletionClient {
  private client: Client;
  private debounceTimers: Map<string, NodeJS.Timeout> = new Map();
  
  constructor() {
    this.client = new Client(
      { name: 'completion-client', version: '1.0.0' },
      { capabilities: {} }
    );
  }
  
  async getCompletions(
    ref: { type: string; name: string },
    argument: { name: string; value: string },
    context?: { arguments: Record<string, string> }
  ): Promise<string[]> {
    
    try {
      const response = await this.client.request(
        {
          method: 'completion/complete',
          params: { ref, argument, context }
        },
        { signal: AbortSignal.timeout(5000) }
      );
      
      return response.completion?.values || [];
    } catch (error) {
      console.warn('Completion failed:', error);
      return [];
    }
  }
  
  // Debounced completion for better UX
  debouncedCompletion(
    key: string,
    ref: { type: string; name: string },
    argument: { name: string; value: string },
    context: { arguments: Record<string, string> } | undefined,
    callback: (completions: string[]) => void,
    delay: number = 300
  ) {
    
    // Clear existing timer for this key
    const existingTimer = this.debounceTimers.get(key);
    if (existingTimer) {
      clearTimeout(existingTimer);
    }
    
    // Set new timer
    const timer = setTimeout(async () => {
      const completions = await this.getCompletions(ref, argument, context);
      callback(completions);
      this.debounceTimers.delete(key);
    }, delay);
    
    this.debounceTimers.set(key, timer);
  }
}
```

### Advanced Implementation Patterns

#### Fuzzy Matching Completion
```typescript
function fuzzyMatch(query: string, candidates: string[]): string[] {
  const lowercaseQuery = query.toLowerCase();
  
  return candidates
    .map(candidate => ({
      candidate,
      score: calculateFuzzyScore(lowercaseQuery, candidate.toLowerCase())
    }))
    .filter(item => item.score > 0)
    .sort((a, b) => b.score - a.score)
    .map(item => item.candidate)
    .slice(0, 100);
}

function calculateFuzzyScore(query: string, candidate: string): number {
  if (candidate.includes(query)) {
    // Exact substring match gets high score
    const startIndex = candidate.indexOf(query);
    return startIndex === 0 ? 100 : 80 - startIndex;
  }
  
  // Character-by-character fuzzy matching
  let queryIndex = 0;
  let score = 0;
  
  for (let i = 0; i < candidate.length && queryIndex < query.length; i++) {
    if (candidate[i] === query[queryIndex]) {
      score += queryIndex === 0 ? 10 : 5; // Higher score for earlier matches
      queryIndex++;
    }
  }
  
  return queryIndex === query.length ? score : 0;
}
```

#### Caching Completion Results
```typescript
class CompletionCache {
  private cache = new Map<string, { data: string[]; timestamp: number }>();
  private readonly TTL = 5 * 60 * 1000; // 5 minutes
  
  getCacheKey(ref: any, argument: any, context?: any): string {
    return JSON.stringify({ ref, argument, context });
  }
  
  get(key: string): string[] | null {
    const entry = this.cache.get(key);
    if (entry && Date.now() - entry.timestamp < this.TTL) {
      return entry.data;
    }
    
    this.cache.delete(key);
    return null;
  }
  
  set(key: string, data: string[]): void {
    this.cache.set(key, {
      data,
      timestamp: Date.now()
    });
    
    // Cleanup old entries periodically
    if (this.cache.size > 1000) {
      this.cleanup();
    }
  }
  
  private cleanup(): void {
    const now = Date.now();
    for (const [key, entry] of this.cache.entries()) {
      if (now - entry.timestamp >= this.TTL) {
        this.cache.delete(key);
      }
    }
  }
}
```

## Best Practices for Implementation

### Performance Optimization

1. **Implement Debouncing**
   - Delay completion requests while user is actively typing
   - Cancel previous requests when new ones are made
   - Typical debounce delay: 200-500ms

2. **Use Caching**
   - Cache completion results for repeated queries
   - Implement TTL (Time To Live) for cache entries
   - Clear cache when underlying data changes

3. **Limit Result Sets**
   - Return maximum 100 suggestions per request
   - Implement pagination for large result sets
   - Use `hasMore` flag to indicate additional results

4. **Optimize Matching Algorithms**
   - Prefer exact prefix matches over fuzzy matching
   - Use efficient string matching algorithms
   - Pre-sort common suggestions by relevance

### User Experience Guidelines

1. **Responsive Feedback**
   - Show loading indicators during completion requests
   - Display "No results" message when appropriate
   - Handle network timeouts gracefully

2. **Intelligent Suggestions**
   - Sort suggestions by relevance, not just alphabetically
   - Show most commonly used options first
   - Consider user's historical choices

3. **Context Awareness**
   - Use previously entered arguments to refine suggestions
   - Adapt suggestions based on current workflow
   - Remember user preferences across sessions

### Security Considerations

1. **Input Validation**
   - Validate all completion parameters
   - Sanitize user input to prevent injection attacks
   - Limit input length to prevent DoS attacks

2. **Rate Limiting**
   - Implement per-client rate limits
   - Use exponential backoff for repeated failures
   - Monitor for abuse patterns

3. **Access Control**
   - Respect user permissions for file system completions
   - Don't expose sensitive information in suggestions
   - Log completion requests for audit purposes

4. **Resource Protection**
   - Set timeouts for completion operations
   - Limit memory usage for large datasets
   - Prevent resource exhaustion attacks

### Error Handling Best Practices

1. **Graceful Degradation**
   - Return empty results instead of errors when possible
   - Provide fallback suggestions when primary source fails
   - Continue functioning even with incomplete data

2. **Clear Error Messages**
   - Use standard JSON-RPC error codes
   - Provide helpful error descriptions
   - Include error context when useful

3. **Logging and Monitoring**
   - Log completion request patterns
   - Monitor completion success rates
   - Track performance metrics
   - Alert on unusual error patterns

### Testing Strategies

1. **Unit Testing**
   - Test individual completion functions
   - Verify parameter validation
   - Test edge cases and error conditions

2. **Integration Testing**
   - Test complete client-server completion flow
   - Verify context-aware completions work correctly
   - Test with various input sizes and patterns

3. **Performance Testing**
   - Measure completion response times
   - Test with large datasets
   - Verify caching effectiveness
   - Load test with multiple concurrent requests

4. **User Experience Testing**
   - Test debouncing behavior
   - Verify suggestion relevance
   - Test error handling from user perspective
   - Validate accessibility features

The MCP completion feature provides a powerful foundation for building intelligent, user-friendly interfaces that adapt to user context and provide helpful suggestions throughout the interaction process.