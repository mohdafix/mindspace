const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const axios = require("axios");

// Define the secret key
const openAiApiKey = defineSecret("OPENAI_API_KEY");

exports.processAiRequest = onCall(
  { secrets: [openAiApiKey] },
  async (request) => {
    // 1. SECURITY: Check if the user is authenticated
    if (!request.auth) {
      throw new HttpsError(
        "unauthenticated",
        "You must be logged in to use the AI."
      );
    }

    const {
      model,
      systemPrompt,
      userMessage,
      base64Images,
      history,
      tools,
      toolResults,
    } = request.data;

    // 2. Build the messages array
    const messages = [
      { role: "system", content: systemPrompt },
    ];

    if (history) {
      for (const turn of history) {
        messages.push({ role: turn.role || "user", content: turn.content || "" });
      }
    }

    let userContent = userMessage;
    if (base64Images && base64Images.length > 0) {
      userContent = [{ type: "text", text: userMessage }];
      for (const b64 of base64Images) {
        userContent.push({
          type: "image_url",
          image_url: { url: `data:image/jpeg;base64,${b64}` },
        });
      }
    }
    messages.push({ role: "user", content: userContent });

    if (toolResults) {
      messages.push(...toolResults);
    }

    const body = {
      model: model || "gpt-4o-mini",
      messages: messages,
    };

    if (tools && tools.length > 0) {
      body.tools = tools;
      body.tool_choice = "auto";
    }

    // 3. Make the secure request to OpenAI using the secret key
    try {
      const response = await axios.post(
        "https://api.openai.com/v1/chat/completions",
        body,
        {
          headers: {
            "Authorization": `Bearer ${openAiApiKey.value()}`,
            "Content-Type": "application/json",
          },
        }
      );

      const choice = response.data.choices[0];
      const message = choice.message;

      // 4. Check for tool calls and return
      if (message.tool_calls && message.tool_calls.length > 0) {
        const calls = message.tool_calls.map((call) => {
          return {
            toolName: call.function.name,
            arguments: JSON.parse(call.function.arguments),
            callId: call.id,
          };
        });
        return { type: "tool_calls", calls: calls };
      }

      return { type: "text", text: message.content || "" };
    } catch (error) {
      console.error("AI Request failed:", error.response?.data || error.message);
      throw new HttpsError("internal", "Failed to communicate with AI provider.");
    }
  }
);
