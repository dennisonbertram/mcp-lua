# MCP Sampling Feature - Complete Technical Specification

## 1. What is Sampling in MCP and How Does It Work?

### Overview
MCP sampling is a protocol feature that enables **servers to request language model generations from clients**. This creates a powerful paradigm where:
- **Servers** can leverage AI capabilities without direct model access
- **Clients** maintain full control over model selection, security, and user approval
- **Users** retain oversight of all AI interactions through client applications

### Core Workflow
1. **Server Request**: MCP server makes a `sampling/createMessage` request
2. **Client Processing**: Client receives request and presents to user (if configured)
3. **User Approval**: User reviews and approves/modifies the sampling request
4. **Model Execution**: Client executes the request using available LLM
5. **Response Return**: Generated content is returned to the requesting server

### Key Benefits
- **Nested AI Interactions**: Enables sophisticated agentic workflows
- **Security**: Client-side control prevents unauthorized model access
- **Flexibility**: Supports multiple content types and model preferences
- **Transparency**: Users see and can modify all AI requests

## 2. Message Structures for Sampling Requests and Responses

### Client Capability Declaration
Clients must declare sampling capability during initialization:

```json
{
  "method": "initialize",
  "params": {
    "capabilities": {
      "sampling": {}
    }
  }
}
```

### Sampling Request Structure
```json
{
  "method": "sampling/createMessage",
  "params": {
    "messages": [
      {
        "role": "user|assistant|system",
        "content": {
          "type": "text|image|audio",
          "text": "string content for text type",
          "data": "base64 encoded data for image/audio",
          "mimeType": "image/jpeg or audio/wav for media types"
        }
      }
    ],
    "modelPreferences": {
      "hints": [
        {"name": "claude-3-sonnet"},
        {"name": "gpt-4"}
      ],
      "intelligencePriority": 0.8,
      "speedPriority": 0.5,
      "costPriority": 0.2
    },
    "systemPrompt": "Optional system prompt text",
    "maxTokens": 1000,
    "temperature": 0.7,
    "stopSequences": ["STOP", "END"]
  }
}
```

### Sampling Response Structure
```json
{
  "result": {
    "role": "assistant",
    "content": {
      "type": "text",
      "text": "Generated response content"
    },
    "model": "claude-3-sonnet",
    "stopReason": "end_turn|max_tokens|stop_sequence"
  }
}
```

### Error Response Structure
```json
{
  "error": {
    "code": -1,
    "message": "User rejected sampling request",
    "data": {
      "reason": "user_rejection|rate_limit|model_unavailable"
    }
  }
}
```

## 3. Required Parameters for createMessage Sampling Calls

### Mandatory Parameters
- **`messages`**: Array of conversation messages (minimum 1 message required)
  - Each message must have `role` and `content`
  - `role` must be one of: `"user"`, `"assistant"`, `"system"`
  - `content` must specify `type` and appropriate content data

### Content Type Requirements

#### Text Content
```json
{
  "type": "text",
  "text": "The actual text content"
}
```

#### Image Content
```json
{
  "type": "image",
  "data": "base64EncodedImageData",
  "mimeType": "image/jpeg|image/png|image/gif|image/webp"
}
```

#### Audio Content
```json
{
  "type": "audio", 
  "data": "base64EncodedAudioData",
  "mimeType": "audio/wav|audio/mp3|audio/mp4|audio/ogg"
}
```

### Optional Parameters
- **`modelPreferences`**: Model selection hints and priorities
- **`systemPrompt`**: System-level instructions
- **`maxTokens`**: Maximum tokens in response (default varies by client)
- **`temperature`**: Sampling temperature (0.0-1.0, default ~0.7)
- **`stopSequences`**: Array of strings that will stop generation
- **`seed`**: Integer for deterministic generation (if supported)

### Model Preferences Details
```json
{
  "hints": [
    {"name": "preferred-model-name"},
    {"name": "fallback-model-name"}
  ],
  "intelligencePriority": 0.0-1.0,  // Prefer more capable models
  "speedPriority": 0.0-1.0,         // Prefer faster models  
  "costPriority": 0.0-1.0           // Prefer cheaper models
}
```

## 4. LLM Sampling Capabilities in MCP Specification

### Capability Declaration
Clients indicate sampling support during initialization. The capability object can be empty or include additional client-specific configuration:

```json
{
  "capabilities": {
    "sampling": {
      "maxTokens": 4000,           // Optional: client's max token limit
      "supportedModalities": [     // Optional: supported content types
        "text", "image", "audio"
      ],
      "availableModels": [         // Optional: available models
        "claude-3-sonnet",
        "claude-3-haiku",
        "gpt-4"
      ]
    }
  }
}
```

### Model Selection Algorithm
Clients should implement model selection based on:
1. **Explicit Hints**: Check if hinted models are available
2. **Priority Weighting**: Calculate score using priority values
3. **Availability**: Select from available models only
4. **Fallback Strategy**: Use default model if preferences cannot be met

### Security and Approval Mechanisms
- **User Consent**: All sampling requests should be presented to users
- **Content Review**: Allow users to inspect and modify prompts
- **Response Review**: Show generated content before returning to server
- **Rate Limiting**: Implement per-server and per-user limits
- **Audit Logging**: Track all sampling requests and responses

### Error Handling Requirements
Clients must handle these error scenarios:
- **User Rejection**: User declines the sampling request
- **Model Unavailable**: Requested model is not accessible
- **Rate Limiting**: Too many requests from server/user
- **Content Policy**: Request violates content policies
- **Token Limits**: Request exceeds maximum token limits
- **Network Errors**: Communication failures with model providers

## 5. Implementation Examples

### Python SDK Implementation

#### Server-Side Usage (Requesting Sampling)
```python
from mcp import types
from mcp.server import Session

async def my_tool_handler(ctx: RequestContext[Session, None], args: dict):
    # Server requests sampling from client
    messages = [
        types.SamplingMessage(
            role="user",
            content=types.TextContent(
                type="text",
                text=f"Summarize this data: {args['data']}"
            )
        )
    ]
    
    result = await ctx.session.create_message(
        messages=messages,
        max_tokens=500,
        model_preferences=types.ModelPreferences(
            hints=[types.ModelHint(name="claude-3-sonnet")],
            intelligence_priority=0.8
        )
    )
    
    return types.TextContent(
        type="text", 
        text=result.content.text
    )
```

#### Client-Side Handler (Processing Sampling)
```python
from mcp.client import ClientSession
from mcp import types

async def handle_sampling_request(
    context: RequestContext[ClientSession, None],
    params: types.CreateMessageRequestParams
) -> types.CreateMessageResult:
    
    # Present request to user (implementation specific)
    user_approved = await present_to_user(params)
    
    if not user_approved:
        raise Exception("User rejected sampling request")
    
    # Select model based on preferences
    model = select_model(params.model_preferences)
    
    # Execute request with selected model
    response = await execute_llm_request(
        messages=params.messages,
        model=model,
        max_tokens=params.max_tokens,
        temperature=params.temperature
    )
    
    return types.CreateMessageResult(
        role="assistant",
        content=types.TextContent(
            type="text",
            text=response.text
        ),
        model=model
    )
```

### TypeScript SDK Implementation

#### Server-Side Tool with Sampling
```typescript
import { Server } from '@modelcontextprotocol/sdk/server/index.js';
import { z } from 'zod';

const server = new Server({ name: 'example-server', version: '1.0.0' });

server.setRequestHandler(tools.call, async (request) => {
  if (request.params.name === 'summarize') {
    const args = request.params.arguments;
    
    // Request sampling from client
    const response = await server.createMessage({
      messages: [
        {
          role: 'user',
          content: {
            type: 'text',
            text: `Please summarize: ${args.text}`
          }
        }
      ],
      maxTokens: 500,
      modelPreferences: {
        hints: [{ name: 'claude-3-sonnet' }],
        intelligencePriority: 0.8,
        speedPriority: 0.5
      }
    });
    
    return {
      content: [
        {
          type: 'text',
          text: response.content.type === 'text' ? 
            response.content.text : 'Unable to generate summary'
        }
      ]
    };
  }
});
```

#### Client-Side Sampling Handler
```typescript
import { Client } from '@modelcontextprotocol/sdk/client/index.js';

const client = new Client(
  { name: 'example-client', version: '1.0.0' },
  { capabilities: { sampling: {} } }
);

// Register sampling handler
client.setSamplingHandler(async (request) => {
  const { messages, modelPreferences, maxTokens } = request;
  
  // User approval flow (implementation specific)
  const approved = await getUserApproval(request);
  if (!approved) {
    throw new Error('User rejected sampling request');
  }
  
  // Model selection
  const selectedModel = selectBestModel(modelPreferences);
  
  // Execute LLM request
  const result = await executeLLMCall({
    messages,
    model: selectedModel,
    maxTokens,
    temperature: request.temperature
  });
  
  return {
    role: 'assistant',
    content: {
      type: 'text',
      text: result.content
    },
    model: selectedModel,
    stopReason: result.stopReason
  };
});
```

### Multi-Modal Example
```typescript
// Server requesting image analysis
const imageAnalysisResponse = await server.createMessage({
  messages: [
    {
      role: 'user',
      content: {
        type: 'image',
        data: base64ImageData,
        mimeType: 'image/jpeg'
      }
    },
    {
      role: 'user', 
      content: {
        type: 'text',
        text: 'What do you see in this image?'
      }
    }
  ],
  maxTokens: 1000,
  modelPreferences: {
    hints: [{ name: 'claude-3-sonnet' }],
    intelligencePriority: 0.9  // Prefer more capable model for vision
  }
});
```

## Best Practices for Implementation

### Security
1. **Always require user approval** for sampling requests
2. **Validate all content** before processing
3. **Implement rate limiting** per server and per user
4. **Log all requests** for audit purposes
5. **Sanitize responses** before returning to servers

### User Experience
1. **Present clear summaries** of sampling requests to users
2. **Allow prompt editing** before execution
3. **Show model selection** and reasoning
4. **Provide response preview** before sending to server
5. **Enable request history** for user review

### Error Handling
1. **Graceful degradation** when models are unavailable
2. **Clear error messages** for users and servers
3. **Retry logic** for transient failures
4. **Timeout handling** for long-running requests
5. **Resource cleanup** on failures

### Performance
1. **Cache model responses** when appropriate
2. **Implement request batching** for efficiency
3. **Use streaming responses** for long generations
4. **Monitor resource usage** and implement limits
5. **Optimize model selection** algorithms