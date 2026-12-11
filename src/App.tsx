import { useState, type ReactNode } from 'react';
import readmeDoc from '../README.md?raw';
import gameVisionDoc from '../docs/GAME_VISION.md?raw';
import gameDesignDoc from '../docs/GAME_DESIGN_DOCUMENT.md?raw';
import technicalDesignDoc from '../docs/TECHNICAL_DESIGN.md?raw';
import roadmapDoc from '../docs/ROADMAP.md?raw';
import agentInstructionsDoc from '../docs/AI_AGENT_INSTRUCTIONS.md?raw';

interface ProjectDoc {
  id: string;
  title: string;
  path: string;
  status: string;
  content: string;
}

const PROJECT_DOCS: ProjectDoc[] = [
  {
    id: 'readme',
    title: 'README',
    path: 'README.md',
    status: 'Initialized',
    content: readmeDoc,
  },
  {
    id: 'vision',
    title: 'Game Vision',
    path: 'docs/GAME_VISION.md',
    status: 'Awaiting creator vision',
    content: gameVisionDoc,
  },
  {
    id: 'gdd',
    title: 'Game Design',
    path: 'docs/GAME_DESIGN_DOCUMENT.md',
    status: 'Not yet defined',
    content: gameDesignDoc,
  },
  {
    id: 'tech',
    title: 'Technical Design',
    path: 'docs/TECHNICAL_DESIGN.md',
    status: 'Pending vision & engine',
    content: technicalDesignDoc,
  },
  {
    id: 'roadmap',
    title: 'Roadmap',
    path: 'docs/ROADMAP.md',
    status: 'Not started',
    content: roadmapDoc,
  },
  {
    id: 'agent',
    title: 'Agent Rules',
    path: 'docs/AI_AGENT_INSTRUCTIONS.md',
    status: 'Active',
    content: agentInstructionsDoc,
  },
];

const MILESTONES = [
  { label: 'Game vision defined', done: false },
  { label: 'Core gameplay documented', done: false },
  { label: 'Engine and technical architecture selected', done: false },
  { label: 'Prototype implemented', done: false },
];

const DIRECTORIES = [
  { path: 'docs/', note: 'Vision, GDD, technical design, roadmap, agent instructions' },
  { path: 'game/', note: 'Empty scaffold (.gitkeep) — awaiting engine & gameplay' },
  { path: 'assets/art/', note: 'Empty scaffold (.gitkeep)' },
  { path: 'assets/audio/', note: 'Empty scaffold (.gitkeep)' },
  { path: 'assets/ui/', note: 'Empty scaffold (.gitkeep)' },
  { path: 'assets/fonts/', note: 'Empty scaffold (.gitkeep)' },
  { path: 'tests/', note: 'Empty scaffold (.gitkeep)' },
  { path: 'tools/', note: 'Empty scaffold (.gitkeep)' },
];

function renderMarkdownLines(raw: string) {
  const lines = raw.split('\n');
  const elements: ReactNode[] = [];
  let inCodeBlock = false;
  let codeLines: string[] = [];

  lines.forEach((line, index) => {
    if (line.trim().startsWith('```')) {
      if (inCodeBlock) {
        elements.push(
          <pre
            key={`code-${index}`}
            className="my-3 overflow-x-auto rounded-lg border border-zinc-800 bg-zinc-950 p-4 font-mono text-xs leading-relaxed text-zinc-200"
          >
            {codeLines.join('\n')}
          </pre>
        );
        codeLines = [];
        inCodeBlock = false;
      } else {
        inCodeBlock = true;
      }
      return;
    }

    if (inCodeBlock) {
      codeLines.push(line);
      return;
    }

    if (line.startsWith('# ')) {
      elements.push(
        <h1 key={index} className="mb-3 text-2xl font-semibold tracking-tight text-zinc-100">
          {line.slice(2)}
        </h1>
      );
    } else if (line.startsWith('## ')) {
      elements.push(
        <h2 key={index} className="mt-6 mb-2 text-base font-semibold text-zinc-100">
          {line.slice(3)}
        </h2>
      );
    } else if (line.startsWith('> ')) {
      elements.push(
        <blockquote
          key={index}
          className="my-3 border-l-2 border-amber-500/70 bg-amber-500/5 px-3 py-2 text-sm text-amber-200"
        >
          {line.slice(2)}
        </blockquote>
      );
    } else if (line.startsWith('- [ ] ')) {
      elements.push(
        <div key={index} className="my-1 flex items-center gap-2.5 text-sm text-zinc-300">
          <span className="inline-block h-3.5 w-3.5 rounded border border-zinc-600 bg-zinc-900" />
          <span>{line.slice(6)}</span>
        </div>
      );
    } else if (line.startsWith('- ')) {
      elements.push(
        <li key={index} className="ml-5 list-disc py-0.5 text-sm leading-relaxed text-zinc-300">
          {line.slice(2)}
        </li>
      );
    } else if (/^\d+\.\s/.test(line)) {
      elements.push(
        <li key={index} className="ml-5 list-decimal py-0.5 text-sm leading-relaxed text-zinc-300">
          {line.replace(/^\d+\.\s/, '')}
        </li>
      );
    } else if (line.trim() === '') {
      elements.push(<div key={index} className="h-2" />);
    } else {
      elements.push(
        <p key={index} className="text-sm leading-relaxed text-zinc-300">
          {line}
        </p>
      );
    }
  });

  return elements;
}

export default function App() {
  const [selectedId, setSelectedId] = useState<string>('readme');
  const activeDoc = PROJECT_DOCS.find((doc) => doc.id === selectedId) ?? PROJECT_DOCS[0];

  return (
    <div className="min-h-screen bg-zinc-950 text-zinc-100">
      <header className="border-b border-zinc-800/80 bg-zinc-900/60">
        <div className="mx-auto flex max-w-6xl flex-col gap-2 px-6 py-5 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <p className="font-mono text-xs uppercase tracking-widest text-amber-400">
              AgakaminoShanks / PingPongKing
            </p>
            <h1 className="mt-1 text-xl font-semibold tracking-tight text-zinc-50">
              Project Workspace &amp; Documentation
            </h1>
          </div>
          <div className="flex flex-wrap items-center gap-3">
            <span className="rounded-md border border-sky-500/30 bg-sky-500/10 px-3 py-1.5 text-xs text-sky-200">
              Stage 2 Package Ready · Godot 4.8
            </span>
            <a
              href="/pingpongking-stage-2-core-pong.zip"
              download="pingpongking-stage-2-core-pong.zip"
              className="rounded-md border border-amber-400/50 bg-amber-500/20 px-3.5 py-1.5 text-xs font-semibold text-amber-100 transition-colors hover:bg-amber-500/30"
            >
              Download Stage 2 ZIP (19 files)
            </a>
          </div>
        </div>
      </header>

      <main className="mx-auto grid max-w-6xl gap-6 px-6 py-8 lg:grid-cols-[300px_1fr]">
        <aside className="space-y-6">
          <section className="rounded-xl border border-zinc-800 bg-zinc-900/50 p-4">
            <h2 className="text-xs font-semibold uppercase tracking-wider text-zinc-400">
              Documents
            </h2>
            <nav className="mt-3 space-y-1">
              {PROJECT_DOCS.map((doc) => {
                const isSelected = doc.id === activeDoc.id;
                return (
                  <button
                    key={doc.id}
                    type="button"
                    onClick={() => setSelectedId(doc.id)}
                    className={`flex w-full items-center justify-between rounded-lg px-3 py-2 text-left text-sm transition-colors ${
                      isSelected
                        ? 'bg-zinc-800 text-zinc-50'
                        : 'text-zinc-400 hover:bg-zinc-800/50 hover:text-zinc-200'
                    }`}
                  >
                    <span className="font-medium">{doc.title}</span>
                    <span className="font-mono text-[11px] text-zinc-500">
                      {doc.path.split('/').pop()}
                    </span>
                  </button>
                );
              })}
            </nav>
          </section>

          <section className="rounded-xl border border-zinc-800 bg-zinc-900/50 p-4">
            <h2 className="text-xs font-semibold uppercase tracking-wider text-zinc-400">
              Project Status
            </h2>
            <ul className="mt-3 space-y-2.5">
              {MILESTONES.map((item) => (
                <li key={item.label} className="flex items-start gap-2.5 text-xs text-zinc-300">
                  <span className="mt-0.5 inline-block h-3.5 w-3.5 shrink-0 rounded border border-zinc-600 bg-zinc-950" />
                  <span>{item.label}</span>
                </li>
              ))}
            </ul>
          </section>

          <section className="rounded-xl border border-zinc-800 bg-zinc-900/50 p-4">
            <h2 className="text-xs font-semibold uppercase tracking-wider text-zinc-400">
              Scaffold Directories
            </h2>
            <ul className="mt-3 space-y-2">
              {DIRECTORIES.map((dir) => (
                <li key={dir.path} className="text-xs">
                  <span className="font-mono text-zinc-200">{dir.path}</span>
                  <p className="text-zinc-500">{dir.note}</p>
                </li>
              ))}
            </ul>
          </section>
        </aside>

        <section className="rounded-xl border border-zinc-800 bg-zinc-900/40 p-6">
          <div className="mb-5 flex flex-wrap items-center justify-between gap-2 border-b border-zinc-800 pb-4">
            <div>
              <p className="font-mono text-xs text-zinc-500">{activeDoc.path}</p>
              <h2 className="mt-0.5 text-lg font-semibold text-zinc-100">{activeDoc.title}</h2>
            </div>
            <span className="rounded border border-zinc-700 bg-zinc-800/80 px-2.5 py-1 font-mono text-xs text-zinc-300">
              {activeDoc.status}
            </span>
          </div>

          <article className="max-w-none">{renderMarkdownLines(activeDoc.content)}</article>
        </section>
      </main>
    </div>
  );
}
