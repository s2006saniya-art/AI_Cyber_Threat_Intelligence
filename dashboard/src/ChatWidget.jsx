
import { useEffect, useRef, useState } from "react";
import ReactMarkdown from "react-markdown";
import remarkGfm from "remark-gfm";
import "./ChatWidget.css";

const initialMessage = {
  role: "assistant",
  text: "Hello! I'm CyberIntel AI Assistant. Ask me about cyberattacks, security recommendations, or your platform's alert statistics.",
};

function ChatWidget({ apiBase }) {
  const [isOpen, setIsOpen] = useState(false);
  const [messages, setMessages] = useState([initialMessage]);
  const [input, setInput] = useState("");
  const [isSending, setIsSending] = useState(false);
  const [error, setError] = useState("");
  const messageEndRef = useRef(null);

  useEffect(() => {
    messageEndRef.current?.scrollIntoView({ behavior: "smooth" });
  }, [messages, isSending, isOpen]);

  async function sendMessage(event) {
    event?.preventDefault();
    const message = input.trim();
    if (!message || isSending) return;

    setMessages((current) => [...current, { role: "user", text: message }]);
    setInput("");
    setError("");
    setIsSending(true);

    try {
      const response = await fetch(`${apiBase}/api/chat`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ message }),
      });

      const data = await response.json().catch(() => ({}));

      if (!response.ok) {
        const detail = data.detail || `Request failed (${response.status})`;
        throw new Error(
          typeof detail === "string" ? detail : JSON.stringify(detail)
        );
      }

      setMessages((current) => [
        ...current,
        {
          role: "assistant",
          text: data.reply || "I couldn't generate a response.",
        },
      ]);
    } catch (sendError) {
      setError(
        sendError.message ||
          "Could not connect to the assistant. Check that the backend is running."
      );
    } finally {
      setIsSending(false);
    }
  }

  function handleKeyDown(event) {
    if (event.key === "Enter" && !event.shiftKey) {
      event.preventDefault();
      sendMessage();
    }
  }

  return (
    <div className="cyber-chat-widget">
      {isOpen && (
        <section
          className="cyber-chat-panel"
          aria-label="CyberIntel AI Assistant"
        >
          <header className="cyber-chat-header">
            <div className="cyber-chat-brand-icon" aria-hidden="true">
              ✦
            </div>

            <div className="cyber-chat-heading">
              <strong>CyberIntel Assistant</strong>
              <span><i /> Ready to help</span>
            </div>

            <button
              className="cyber-chat-close"
              type="button"
              onClick={() => setIsOpen(false)}
              aria-label="Close chat"
            >
              ×
            </button>
          </header>

          <div className="cyber-chat-messages" aria-live="polite">
            <div className="cyber-chat-date-label">
              CYBERSECURITY ASSISTANCE
            </div>

            {messages.map((item, index) => (
              <div
                className={`cyber-chat-message-row ${item.role}`}
                key={`${item.role}-${index}`}
              >
                {item.role === "assistant" && (
                  <span className="cyber-chat-avatar">✦</span>
                )}

                <div className="cyber-chat-bubble">
                  {item.role === "assistant" ? (
                    <ReactMarkdown remarkPlugins={[remarkGfm]}>
                      {item.text}
                    </ReactMarkdown>
                  ) : (
                    item.text
                  )}
                </div>
              </div>
            ))}

            {isSending && (
              <div className="cyber-chat-message-row assistant">
                <span className="cyber-chat-avatar">✦</span>
                <div className="cyber-chat-bubble cyber-chat-typing">
                  Thinking...
                </div>
              </div>
            )}

            {error && <p className="cyber-chat-error">{error}</p>}

            <div ref={messageEndRef} />
          </div>

          <div className="cyber-chat-suggestions">
            {[
              "Explain DDoS attack",
              "How many critical alerts are there?",
            ].map((suggestion) => (
              <button
                type="button"
                key={suggestion}
                disabled={isSending}
                onClick={() => setInput(suggestion)}
              >
                {suggestion}
              </button>
            ))}
          </div>

          <form className="cyber-chat-composer" onSubmit={sendMessage}>
            <textarea
              value={input}
              onChange={(event) => setInput(event.target.value)}
              onKeyDown={handleKeyDown}
              placeholder="Ask about a cyber threat..."
              rows={1}
              maxLength={500}
              aria-label="Type your message"
            />

            <button
              type="submit"
              disabled={!input.trim() || isSending}
              aria-label="Send message"
            >
              ➤
            </button>
          </form>

          <div className="cyber-chat-footer">
            Responses use the platform's current knowledge base and alert database.
          </div>
        </section>
      )}

      <button
        className={`cyber-chat-launcher ${isOpen ? "is-open" : ""}`}
        type="button"
        onClick={() => setIsOpen((open) => !open)}
        aria-label={
          isOpen ? "Close CyberIntel assistant" : "Open CyberIntel assistant"
        }
        aria-expanded={isOpen}
      >
        {isOpen ? "×" : "✦"}
        {!isOpen && (
          <span className="cyber-chat-launcher-label">Ask CyberIntel</span>
        )}
      </button>
    </div>
  );
}

export default ChatWidget;
