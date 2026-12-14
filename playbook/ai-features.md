<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY INSIDE A PROJECT: the master is _playbook/playbook/ai-features.md. -->

# Playbook topic: Building features on AI models

Read this file before building anything that calls a language model or another AI model: a chat, a summary, a search, an assistant that takes actions, writing or checking text, reading images or documents. It is one part of the Engineering Playbook: the core, `ENGINEERING_PLAYBOOK.md`, is loaded in every session and its index lists every topic file. Section numbers are the same in every file, so a rule that cites “4.18” is found through that index.

This file is **reference**: rules taken from the providers’ own documents and OWASP, named under “Sources”. It is about AI inside a product; the agent’s own tools are in `ai-tooling.md` (4.46).

Last checked: 2026-12-02.

---

### 4.52 Building features on AI models

**Before building**
1. **Is a model the right tool?** A rule, a search index or a form is cheaper, faster and always gives the same answer. Use a model where the input is messy language or pictures and a good-enough answer is useful.
2. **Model names, prices and limits change often: never from memory.** Before choosing or changing a model, read the provider’s current documents (for Claude, the `claude-api` skill of 4.46 and docs.anthropic.com). Default to the provider’s current recommended model, and a smaller, cheaper one for simple, high-volume work.
3. **Fewest accounts (directive 19):** one provider unless there is a reason, using an account the owner already has. The API key is a new key in the keys store (4.44), with a spending limit set at the provider.

**Keys and cost**
1. The API key lives only on the server; the browser, the app or the extension calls our server, never the provider directly (4.48).
2. **Every AI endpoint has a rate limit per person and a daily cap for the whole project** (4.18), because each call costs money and a loop or an abuser can run up a bill in hours.
3. Cap the length of what a person can send and of the answer (`max_tokens`). Use prompt caching for long, repeated instructions, and the batch API for work that can wait. Record the tokens used per feature, so the cost is known (4.29).

**Prompt injection: the model’s input is untrusted**
1. Anything the model reads that a stranger could have written (a message, a web page, an email, a document, a product review, a file name) can contain instructions. **The model will sometimes follow them.** No prompt wording fully prevents this.
2. So the model’s **powers are limited by code, not by the prompt:** it can call only the tools it needs, each tool checks the person’s own permissions on the server (4.49), and the model never holds a key or a session with more rights than the person using it.
3. **Anything that cannot be undone, costs money, sends a message or changes other people’s data waits for a person’s yes,** shown clearly with what will happen. The model proposes; a person approves.
4. **The model’s output is untrusted too.** Never run it as code or a query, never put it into a page as HTML without escaping (4.18), and check links and structured output against a schema before use.
5. Never put secrets, other customers’ data or admin-only facts into a prompt that a person can steer: assume what is in the prompt can come out in the answer.

**Getting good answers**
1. Clear instructions in a system prompt, with the context the model needs and examples of good answers; ask for structured output (JSON matching a schema) wherever code reads the answer.
2. **Ground answers in our own data** (search our documents or database and give the model the relevant parts) when the answer must be true to the business, and ask it to say “I don’t know” when the data does not answer.
3. Stream long answers so the person sees words at once; show a clear state while it works and a clear error when it fails (4.47).
4. Handle the provider being slow, overloaded or down: a timeout, retries with growing waits, and a plain fallback (4.48).

**Testing: evaluations**
1. Keep a set of real example inputs (at least 20, including hard and hostile ones) with what a good answer must contain or must not contain, in the repository.
2. Run it whenever the prompt, the model or the tools change, and compare with the last run before shipping. Checks by code first (format, required facts, forbidden words); a second model as a judge only for what code cannot check, with its verdicts spot-read by a person.
3. Include injection tests: inputs that try to make it ignore instructions, reveal the system prompt or call a tool it should not.

**People and honesty**
1. Say when a person is talking to an AI or reading text an AI wrote, and let them reach a human for anything that matters (money, complaints, health, legal).
2. Personal data sent to a provider is covered by the privacy policy (4.29), sent only as needed, and the provider’s data terms are checked (whether inputs are kept or used for training).
3. AI output that a customer will see in the business’s name (product text, replies) is checked by a person until the evaluations show it can be trusted for that job (directive 14).
4. Logs of prompts and answers hold personal data: keep them only as long as needed, like any other personal data.

**Sources:** OWASP Top 10 for LLM and Generative AI Applications (genai.owasp.org); Anthropic documents on prompt engineering, tool use, prompt caching, batch processing and evaluations (docs.anthropic.com); Anthropic’s guidance on mitigating prompt injection and jailbreaks; NIST AI Risk Management Framework (nist.gov/itl/ai-risk-management-framework).
