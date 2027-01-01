// The C# demonstration with the shared pages.  It answers questions from the pages in the web folder, which it opens in a window.
//
//   dotnet run --project demos/csharp -c Release                          Show the window
//   dotnet run --project demos/csharp -c Release -- --port 8123 --serve   Only answer questions, for a test or another browser
using System.Diagnostics;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Text.Encodings.Web;
using System.Text.Json;
using System.Text.Json.Nodes;
using CSharpDemo;

var files = new Dictionary<string, (string Name, string Kind)>
{
    ["/"] = ("index.html", "text/html"), ["/style.css"] = ("style.css", "text/css"), ["/app.js"] = ("app.js", "text/javascript"), ["/code.js"] = ("code.js", "text/javascript"),
    ["/text.json"] = ("text.json", "application/json"),
};
var json = new JsonSerializerOptions { Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping };
string web = Path.Combine(AppContext.BaseDirectory, "web");
int option = Array.IndexOf(args, "--port");
bool always = args.Contains("--serve");
long stopAt = long.MaxValue; // Milliseconds

var server = new TcpListener(IPAddress.Loopback, option < 0 ? 0 : int.Parse(args[option + 1])); // Only from this computer
server.Start();
string address = $"http://127.0.0.1:{((IPEndPoint)server.LocalEndpoint).Port}/";
Console.WriteLine($"The demonstration is at {address}\nIt stops when you close its window, or press Ctrl+C here.");
_ = Task.Run(async () =>
{
    while (true)
    {
        TcpClient client = await server.AcceptTcpClientAsync();
        _ = Task.Run(() => Serve(client));
    }
});
if (!always) OpenWindow(address);
while (always || Environment.TickCount64 < Volatile.Read(ref stopAt)) await Task.Delay(200);

async Task Serve(TcpClient client)
{
    using (client)
    {
        try
        {
            NetworkStream stream = client.GetStream();
            var reader = new StreamReader(stream, Encoding.ASCII);
            string? request = await reader.ReadLineAsync(), line;
            if (request == null) return; // The browser opens some connections that it does not use
            do line = await reader.ReadLineAsync(); while (!string.IsNullOrEmpty(line));
            string[] target = request.Split(' ')[1].Split('?', 2);
            string status = "200 OK", kind = "application/json";
            byte[] body = Array.Empty<byte>();
            // When the page closes, stop soon, unless there is another request, such as when it is reloaded
            Volatile.Write(ref stopAt, target[0] == "/api/quit" ? Environment.TickCount64 + 3000 : long.MaxValue);
            if (files.TryGetValue(target[0], out var file)) (body, kind) = (await File.ReadAllBytesAsync(Path.Combine(web, file.Name)), file.Kind);
            else if (target[0].StartsWith("/api/")) body = Encoding.UTF8.GetBytes(Answer(target[0][5..], target.Length > 1 ? target[1] : ""));
            else status = "404 Not Found";
            string header = $"HTTP/1.1 {status}\r\nContent-Type: {kind}; charset=utf-8\r\nContent-Length: {body.Length}\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n";
            await stream.WriteAsync(Encoding.ASCII.GetBytes(header).Concat(body).ToArray());
        }
        catch (IOException) { } // The browser closed the connection
    }
}

string Answer(string name, string query)
{
    if (name == "quit") return "{}";
    var watch = Stopwatch.StartNew();
    object answer;
    try
    {
        var values = query.Split('&', StringSplitOptions.RemoveEmptyEntries).Select(pair => pair.Split('=', 2))
            .Where(pair => pair.Length == 2).ToDictionary(pair => WebUtility.UrlDecode(pair[0]), pair => WebUtility.UrlDecode(pair[1]));
        answer = Answers.All[name](values);
    }
    catch (Exception error) { answer = new { problem = $"{error.GetType().Name}: {error.GetBaseException().Message}" }; }
    JsonObject result = JsonSerializer.SerializeToNode(answer, json)!.AsObject();
    result["ms"] = watch.Elapsed.TotalMilliseconds;
    return result.ToJsonString(json);
}

// Use Edge or Chrome to show the page in its own window, or else the usual browser
static void OpenWindow(string address)
{
    string[] arguments = { "--app=" + address, "--window-size=1240,840" };
    string[] folders = { Environment.GetEnvironmentVariable("ProgramFiles(x86)") ?? "", Environment.GetEnvironmentVariable("ProgramFiles") ?? "", Environment.GetEnvironmentVariable("LocalAppData") ?? "" };
    var browsers = new[] { @"Microsoft\Edge\Application\msedge.exe", @"Google\Chrome\Application\chrome.exe" }.SelectMany(name => folders.Select(folder => Path.Combine(folder, name)))
        .Concat(new[] { "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", "/usr/bin/google-chrome", "/usr/bin/chromium", "/usr/bin/microsoft-edge" });
    string? browser = browsers.FirstOrDefault(File.Exists);
    if (browser == null)
    {
        Process.Start(new ProcessStartInfo(address) { UseShellExecute = true });
        return;
    }
    var start = new ProcessStartInfo(browser) { RedirectStandardError = true, RedirectStandardOutput = true };
    foreach (string argument in arguments) start.ArgumentList.Add(argument);
    Process.Start(start);
}
