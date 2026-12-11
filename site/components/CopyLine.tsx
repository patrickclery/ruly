"use client";

import { useEffect, useRef, useState } from "react";

interface CopyLineProps {
  text: string;
  /** what the line is, for the button's accessible name, for example "squash command" */
  label: string;
  className?: string;
}

const CLEAR_AFTER_MS = 4000;

export default function CopyLine({ text, label, className }: CopyLineProps) {
  const [status, setStatus] = useState("");
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);

  useEffect(() => () => {
    if (timer.current) clearTimeout(timer.current);
  }, []);

  function report(message: string) {
    setStatus(message);
    if (timer.current) clearTimeout(timer.current);
    timer.current = setTimeout(() => setStatus(""), CLEAR_AFTER_MS);
  }

  async function copy() {
    try {
      if (!navigator.clipboard) throw new Error("clipboard unavailable");
      await navigator.clipboard.writeText(text);
      report("Copied");
    } catch {
      report("Copy failed. Select the line and copy it by hand.");
    }
  }

  return (
    <div className={className}>
      <div className="flex items-stretch overflow-hidden rounded-control border border-control bg-pane">
        <code
          tabIndex={0}
          aria-label={label}
          className="min-w-0 flex-1 overflow-x-auto whitespace-pre px-3 py-2.5 font-mono text-sm leading-6"
        >
          {text}
        </code>
        <button
          type="button"
          onClick={copy}
          aria-label={`Copy ${label}`}
          className="shrink-0 border-l border-control px-4 text-sm font-semibold hover:bg-hover active:bg-press"
        >
          Copy
        </button>
      </div>
      <p aria-live="polite" className="mt-1 min-h-5 text-sm text-muted">
        {status}
      </p>
    </div>
  );
}
