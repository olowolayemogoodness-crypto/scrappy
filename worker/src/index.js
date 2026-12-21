// Edulink Notes sorter: given a PDF's name and the text of its first pages,
// picks which of the student's courses it belongs to, using Cloudflare's free Workers AI.
const COURSES = {
  "CSC 203": "Discrete Structures: sets, relations, functions, propositional and predicate logic, proofs, mathematical induction, counting, permutations and combinations, pigeonhole principle, recurrence relations, graphs, trees, Boolean algebra as algebraic structure.",
  "ENT 211": "Entrepreneurship and Innovation: entrepreneurs, starting a business, business plans, innovation, creativity, opportunity identification, feasibility, SMEs, startups, funding, marketing, venture management.",
  "SEN 201": "Introduction to Software Engineering: software process, SDLC, waterfall, agile, scrum, requirements engineering, UML, software design, architecture, testing, maintenance, project management, software quality, software crisis.",
  "COS 201": "Computer Programming: writing programs, variables, data types, control structures, loops, functions, arrays, strings, recursion, object-oriented programming, classes, Python/C/C++/Java code, debugging.",
  "MTH 201": "Mathematical Methods: ordinary and partial differential equations, partial derivatives, multiple integrals, Jacobians, Lagrange multipliers, vector calculus (gradient, divergence, curl), series, Laplace and Fourier transforms.",
  "IFT 211": "Digital Logic Design: number systems and binary arithmetic, logic gates, Boolean simplification, Karnaugh maps, combinational circuits (adders, multiplexers, decoders), sequential circuits, flip-flops, counters, registers.",
  "FSEN203": "Mathematical Modelling for Software Engineering: building mathematical models of systems, simulation, formal methods and specification (Z, VDM), state machines, Petri nets, Markov chains, queueing models, optimisation and linear programming.",
};
const MODEL = "@cf/meta/llama-3.3-70b-instruct-fp8-fast";

const json = (body, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } });

export default {
  async fetch(req, env) {
    if (req.method !== "POST" || new URL(req.url).pathname !== "/classify") return json({ error: "not found" }, 404);
    if (!env.APP_TOKEN || req.headers.get("authorization") !== `Bearer ${env.APP_TOKEN}`) return json({ error: "unauthorized" }, 401);

    let name = "", text = "";
    try {
      const b = await req.json();
      name = String(b.name ?? "").slice(0, 200);
      text = String(b.text ?? "").replace(/\s+/g, " ").slice(0, 6000);
    } catch {
      return json({ error: "bad json" }, 400);
    }

    const list = Object.entries(COURSES).map(([c, d]) => `${c} - ${d}`).join("\n");
    const messages = [
      {
        role: "system",
        content:
          "You sort a university student's study PDFs into their courses. " +
          "Reply with JSON only: {\"course\": \"<one code from the list, or NONE>\", \"confidence\": <0 to 1>, \"reason\": \"<under 15 words>\"}. " +
          "Be strict: use NONE unless the main subject of the document clearly matches one course. Documents for other subjects (chemistry, physics, biology, physiology, general studies, other years) are NONE even if they contain maths or computing.\n\nCourses:\n" + list,
      },
      { role: "user", content: `File name: ${name}\n\nText from the first pages:\n${text || "(no text could be read)"}` },
    ];

    let raw = "";
    try {
      const out = await env.AI.run(MODEL, { messages, max_tokens: 120, temperature: 0 });
      raw = typeof out.response === "string" ? out.response : JSON.stringify(out.response ?? "");
    } catch (e) {
      return json({ error: "ai failed", detail: String(e) }, 502);
    }

    const m = raw.match(/\{[\s\S]*\}/);
    let parsed = {};
    try { parsed = m ? JSON.parse(m[0]) : {}; } catch {}
    const norm = (s) => String(s ?? "").toUpperCase().replace(/\s+/g, "");
    const code = Object.keys(COURSES).find((c) => norm(c) === norm(parsed.course)) ?? null;
    const confidence = Math.max(0, Math.min(1, Number(parsed.confidence) || 0));
    return json({ course: code, confidence: code ? confidence : 0, reason: String(parsed.reason ?? "").slice(0, 120) });
  },
};
