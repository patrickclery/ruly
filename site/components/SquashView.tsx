"use client";

import { useState } from "react";
import Tabs, { panelId, tabId } from "@/components/Tabs";
import { isMainOutput, type CorpusFile, type Recipe } from "@/lib/squash-data";

interface SquashViewProps {
  recipes: Recipe[];
  corpus: CorpusFile[];
}

export default function SquashView({ recipes }: SquashViewProps) {
  const [recipeName, setRecipeName] = useState(recipes[0].name);
  const recipe = recipes.find((r) => r.name === recipeName) ?? recipes[0];
  const main = recipe.outputs.find(isMainOutput);
  const lines = main ? main.content.replace(/\n$/, "").split("\n") : [];

  return (
    <div>
      <Tabs
        label="Recipe"
        idPrefix="recipe"
        items={recipes.map((r) => ({
          id: r.name,
          content: (
            <>
              <span className="block font-mono">{r.name}</span>
              <span className="block text-sm">{r.description}</span>
            </>
          ),
        }))}
        selected={recipe.name}
        onSelect={setRecipeName}
        className="grid grid-cols-2 gap-2 lg:grid-cols-5"
        tabClassName="text-left"
      />
      <div role="tabpanel" id={panelId("recipe")} aria-labelledby={tabId("recipe", recipe.name)}>
        <code className="font-mono">{recipe.command}</code>
        {main?.sections.map((section) => (
          <div key={section.source}>
            <p className="font-mono">{section.source}</p>
            <pre className="whitespace-pre-wrap font-mono">
              {lines.slice(section.startLine - 1, section.endLine).join("\n")}
            </pre>
          </div>
        ))}
      </div>
    </div>
  );
}
