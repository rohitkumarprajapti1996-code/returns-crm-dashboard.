const fs = require("node:fs");
const vm = require("node:vm");
const acorn = require("acorn");

const files = ["index.html", "docs/index.html"];
let failed = false;

for (const file of files) {
  const html = fs.readFileSync(file, "utf8");
  const scriptTags = [...html.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script\s*>/gi)];
  const inlineScripts = scriptTags.filter((match) => !/\bsrc\s*=/i.test(match[1]));
  if (inlineScripts.length === 0) {
    console.error("FAIL: " + file + ": no inline JavaScript blocks found.");
    failed = true;
    continue;
  }

  inlineScripts.forEach((match, index) => {
    try {
      new vm.Script(match[2], { filename: file + ":inline-script-" + (index + 1) });
      console.log("PASS: " + file + " inline JavaScript block " + (index + 1) + " parses.");
    } catch (error) {
      failed = true;
      console.error("FAIL: " + file + " inline JavaScript block " + (index + 1) + ": " + error.message);
    }
  });

  const loginScript = inlineScripts.find((match) => /function\s+localLogin\s*\(/.test(match[2]));
  let loginIsTopLevel = false;
  if (loginScript) {
    try {
      const ast = acorn.parse(loginScript[2], { ecmaVersion: "latest", sourceType: "script" });
      loginIsTopLevel = ast.body.some((node) => node.type === "FunctionDeclaration" && node.id && node.id.name === "localLogin");
    } catch (error) {
      console.error("FAIL: " + file + ": AST parse failed: " + error.message);
      failed = true;
    }
  }

  const checks = [
    ["login handler exists", /function\s+localLogin\s*\(/.test(html)],
    ["login handler is globally declared", loginIsTopLevel],
    ["Print Projection upload handler exists", /function\s+projectionFilePicked\s*\(/.test(html)],
    ["duplicate All File Pipelines section is absent", !html.includes("All File Pipelines")],
    ["original dashboard pipeline renderer exists", /function\s+pipe\s*\(/.test(html)],
  ];
  checks.push(
    ["warehouse baseline contains no embedded records", html.includes("var WAREHOUSE_BASELINE=[]") && !html.includes("var WAREHOUSE_BASELINE=[{")],
    ["preview dataset contains no embedded records", html.includes("var U=[]") && !html.includes("var U=[{")],
    ["manual approval request flow exists", html.includes('status:isAdmin?"approved":"pending"') && html.includes("pending administrator approval")],
    ["admin access review panel exists", html.includes('id="crmAccessAdmin"') && html.includes("function loadAccessRequests()") && html.includes("function reviewAccessRequest(")],
  );  for (const [label, ok] of checks) {
    console.log((ok ? "PASS" : "FAIL") + ": " + file + ": " + label);
    if (!ok) failed = true;
  }
}

if (failed) process.exit(1);
