import { test, expect } from "@microsoft/tui-test";

// Shell mode (cmd on Windows, bash elsewhere). The regexes match command output, never the typed command line.
const win = process.platform === "win32";
const bin = win ? ".\\hello-tui.exe" : "./hello-tui";
const code = win ? "%ERRORLEVEL%" : "$?";

test.use({ rows: 24, columns: 80 });

for (const [path, key] of [["q", "q"], ["Ctrl+C", "\x03"]]) {
  test(`SEC-2 terminal restored after ${path}`, async ({ terminal }) => {
    terminal.submit(bin);
    await expect(terminal.getByText("? help")).toBeVisible();
    terminal.write(key);
    await expect(terminal.getByText(bin)).toBeVisible();
    terminal.submit(`echo restored-${code}`);
    await expect(terminal.getByText(/restored-\d+/g)).toBeVisible();
  });
}

test("UX-10 piped stdin exits within 5 s", async ({ terminal }) => {
  terminal.submit(`echo x | ${bin}${win ? " & " : "; "}echo piped-${code}`);
  await expect(terminal.getByText(/piped-\d+/g)).toBeVisible({ timeout: 5000 });
  await expect(terminal.getByText("alpha")).toBeVisible();
});
