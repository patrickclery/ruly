"use client";

import { useRef, type KeyboardEvent, type ReactNode } from "react";

export interface TabItem {
  id: string;
  content: ReactNode;
}

interface TabsProps {
  /** accessible name of the tablist */
  label: string;
  items: TabItem[];
  selected: string;
  onSelect: (id: string) => void;
  /** id prefix shared with the panel: tabs are `${idPrefix}-tab-${id}`, the panel is `${idPrefix}-panel` */
  idPrefix: string;
  className?: string;
  tabClassName?: string;
}

export function tabId(idPrefix: string, id: string): string {
  return `${idPrefix}-tab-${id.replace(/[^A-Za-z0-9_-]/g, "_")}`;
}

export function panelId(idPrefix: string): string {
  return `${idPrefix}-panel`;
}

/**
 * Tablist with roving tabindex. Arrow keys move and select (both axes, so the list may wrap or stack),
 * Home and End jump to the first and last tab.
 */
export default function Tabs({ label, items, selected, onSelect, idPrefix, className, tabClassName }: TabsProps) {
  const refs = useRef<Map<string, HTMLButtonElement>>(new Map());

  function move(event: KeyboardEvent<HTMLButtonElement>, index: number) {
    let next: number | null = null;
    if (event.key === "ArrowRight" || event.key === "ArrowDown") next = (index + 1) % items.length;
    if (event.key === "ArrowLeft" || event.key === "ArrowUp") next = (index - 1 + items.length) % items.length;
    if (event.key === "Home") next = 0;
    if (event.key === "End") next = items.length - 1;
    if (next === null) return;
    event.preventDefault();
    const id = items[next].id;
    onSelect(id);
    refs.current.get(id)?.focus();
  }

  return (
    <div role="tablist" aria-label={label} className={className}>
      {items.map((item, index) => {
        const isSelected = item.id === selected;
        return (
          <button
            key={item.id}
            ref={(node) => {
              if (node) refs.current.set(item.id, node);
              else refs.current.delete(item.id);
            }}
            type="button"
            role="tab"
            id={tabId(idPrefix, item.id)}
            aria-selected={isSelected}
            aria-controls={panelId(idPrefix)}
            tabIndex={isSelected ? 0 : -1}
            onClick={() => onSelect(item.id)}
            onKeyDown={(event) => move(event, index)}
            className={tabClassName}
          >
            {item.content}
          </button>
        );
      })}
    </div>
  );
}
