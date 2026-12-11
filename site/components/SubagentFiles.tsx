"use client";

import { useState } from "react";
import Tabs, { panelId, tabId } from "@/components/Tabs";
import type { AgentFile } from "@/lib/squash-data";

export default function SubagentFiles({ agents }: { agents: AgentFile[] }) {
  const [selected, setSelected] = useState(agents[0].path);
  const agent = agents.find((a) => a.path === selected) ?? agents[0];

  return (
    <div className="rounded-pane border border-line bg-pane">
      <Tabs
        label="Subagent files"
        idPrefix="agent"
        items={agents.map((a) => ({ id: a.path, content: a.path }))}
        selected={agent.path}
        onSelect={setSelected}
        className="flex flex-wrap gap-x-1 border-b border-line px-3 pt-2"
        tabClassName="-mb-px min-h-11 border-b-2 border-transparent px-2 font-mono text-[13px] text-muted hover:border-control hover:text-ink active:bg-press aria-selected:border-ink aria-selected:font-semibold aria-selected:text-ink lg:min-h-9"
      />
      <pre
        role="tabpanel"
        id={panelId("agent")}
        aria-labelledby={tabId("agent", agent.path)}
        tabIndex={0}
        className="max-h-[26rem] overflow-y-auto px-4 py-3 font-mono text-[13px] leading-5 break-words whitespace-pre-wrap"
      >
        {agent.content}
      </pre>
    </div>
  );
}
