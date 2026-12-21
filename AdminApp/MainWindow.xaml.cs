using System.Diagnostics;
using System.IO;
using System.Net.Http;
using System.Net.Http.Headers;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Windows;
using System.Windows.Threading;

namespace OWMixDraft;
public partial class MainWindow : Window
{
    readonly HttpClient http = new();
    string? url = "https://akstadglucszaxyyazrm.supabase.co";
    string? key = "sb_publishable_D3C-708-6D4y5zaX1en6Sw_IwA5WDOx";
    string? site, jwt, adminId, sessionId, sessionCode, blueToken, redToken, blueLink, redLink;
    DateTimeOffset? deadline;
    int remaining;
    bool paused;
    bool connectionsLocked;
    sealed record PlayerEntry(string Id, string Nickname, bool Approved)
    {
        public override string ToString() => Approved ? Nickname : "[PENDING] " + Nickname;
    }
    public MainWindow()
    {
        InitializeComponent();
        var path = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "OWMixDraft", "appsettings.json");
        if (!File.Exists(path)) path = Path.Combine(AppContext.BaseDirectory, "appsettings.json");
        if (File.Exists(path))
        {
            using var cfg = JsonDocument.Parse(File.ReadAllText(path));
            url = cfg.RootElement.GetProperty("SupabaseUrl").GetString();
            key = cfg.RootElement.GetProperty("SupabaseAnonKey").GetString();
            site = cfg.RootElement.GetProperty("SiteUrl").GetString();
        }
        url = (Environment.GetEnvironmentVariable("OW_SUPABASE_URL") ?? url)?.TrimEnd('/');
        key = Environment.GetEnvironmentVariable("OW_SUPABASE_ANON_KEY") ?? key;
        site = (Environment.GetEnvironmentVariable("OW_SITE_URL") ?? site)?.TrimEnd('/');
        if (string.IsNullOrWhiteSpace(site)) site = "https://likeiwari.github.io/owmix";
        Connection.Text = url != null && key != null ? "● Supabase configured" : "● Configure Supabase";
        var timer = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(250) };
        timer.Tick += (_, _) => RenderTimer();
        timer.Start();
        var refresh = new DispatcherTimer { Interval = TimeSpan.FromSeconds(3) };
        refresh.Tick += async (_, _) => await LoadSession();
        refresh.Start();
    }
    async Task<JsonDocument> Request(string method, string path, object? body = null)
    {
        if (url == null || key == null) throw new Exception("Enter the Supabase URL and publishable key in Settings.");
        using var request = new HttpRequestMessage(new HttpMethod(method), url + path);
        request.Headers.Add("apikey", key);
        if (jwt != null) request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", jwt);
        if (method == "POST") request.Headers.Add("Prefer", "return=representation");
        if (body != null) request.Content = new StringContent(JsonSerializer.Serialize(body), Encoding.UTF8, "application/json");
        using var response = await http.SendAsync(request);
        var text = await response.Content.ReadAsStringAsync();
        if (!response.IsSuccessStatusCode) throw new Exception(text);
        return JsonDocument.Parse(string.IsNullOrWhiteSpace(text) ? "{}" : text);
    }
    async Task Guard(Func<Task> work) { try { await work(); } catch (Exception ex) { MessageBox.Show(ex.Message, "OW Mix Draft", MessageBoxButton.OK, MessageBoxImage.Warning); } }
    Task Login(bool openRegistration = false)
    {
        if (jwt != null) return Task.CompletedTask;
        var dialog = new LoginWindow { Owner = this };
        if (openRegistration) dialog.OpenRegistration();
        dialog.Submit = async form =>
        {
            try
            {
                var confirmationUrl = (site ?? "https://likeiwari.github.io/owmix") + "/?email-confirmed=1";
                var redirect = "?redirect_to=" + Uri.EscapeDataString(confirmationUrl);
                if (form.IsResend)
                {
                    using var resend = await Request("POST", "/auth/v1/resend" + redirect, new { type = "signup", email = form.Email });
                    form.SetMessage("Confirmation email requested. Check your inbox and spam folder.", false);
                    return false;
                }
                if (form.IsRegistration)
                {
                    using var signup = await Request("POST", "/auth/v1/signup" + redirect, new { email = form.Email, password = form.Password });
                    if (!signup.RootElement.TryGetProperty("access_token", out var token) || token.ValueKind != JsonValueKind.String)
                    {
                        form.SwitchToSignIn("Check your email to confirm the account, then sign in. Already registered? Use your existing password.");
                        return false;
                    }
                    jwt = token.GetString();
                }
                else
                {
                    using var result = await Request("POST", "/auth/v1/token?grant_type=password", new { email = form.Email, password = form.Password });
                    jwt = result.RootElement.GetProperty("access_token").GetString();
                }
                using var user = await Request("GET", "/auth/v1/user");
                adminId = user.RootElement.GetProperty("id").GetString();
                await RestoreLatestSession();
                return true;
            }
            catch (Exception ex)
            {
                jwt = null;
                adminId = null;
                form.SetMessage(FriendlyAuthError(ex));
                return false;
            }
        };
        dialog.ShowDialog();
        return Task.CompletedTask;
    }
    static string FriendlyAuthError(Exception ex)
    {
        if (ex is HttpRequestException or TaskCanceledException)
            return "Cannot reach Supabase. Check your internet connection and try again.";
        try
        {
            using var error = JsonDocument.Parse(ex.Message);
            var root = error.RootElement;
            var code = root.TryGetProperty("error_code", out var value) ? value.GetString() : "";
            return code switch
            {
                "invalid_credentials" => "Email or password is incorrect. If you have no account, choose Register.",
                "email_not_confirmed" => "Confirm your email before signing in. Use Resend confirmation email if needed.",
                "user_already_exists" => "An account with this email already exists. Sign in instead.",
                "signup_disabled" => "Registration is disabled in this Supabase project.",
                "email_address_invalid" => "Enter a valid email address.",
                "weak_password" => "Choose a stronger password.",
                "over_email_send_rate_limit" => "Too many emails requested. Wait a few minutes before trying again.",
                "over_request_rate_limit" => "Too many attempts. Wait a few minutes before trying again.",
                _ => "Authentication failed. Check your details and try again."
            };
        }
        catch { return "Authentication failed. Check your details and try again."; }
    }
    async void Restore_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        if (jwt == null) await Login();
        else await RestoreLatestSession();
    });
    async void Register_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        if (jwt != null) throw new Exception("You are already signed in.");
        await Login(true);
    });
    async Task RestoreLatestSession()
    {
        if (adminId == null) return;
        using var result = await Request("GET", "/rest/v1/sessions?admin_id=eq." + adminId + "&active=eq.true&select=id,code,name,blue_token,red_token&order=created_at.desc&limit=1");
        if (result.RootElement.GetArrayLength() == 0) return;
        var s = result.RootElement[0];
        sessionId = s.GetProperty("id").GetString();
        sessionCode = s.GetProperty("code").GetString();
        blueToken = s.GetProperty("blue_token").GetString();
        redToken = s.GetProperty("red_token").GetString();
        SessionName.Text = s.GetProperty("name").GetString() ?? "";
        CurrentSession.Text = SessionName.Text + "  ·  " + sessionCode;
        RefreshLinks();
        await LoadSession();
        Log("Restored session " + sessionCode);
    }
    async void Create_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        await Login();
        if (jwt == null) return;
        using var result = await Request("POST", "/rest/v1/sessions?select=*", new { name = SessionName.Text.Trim(), admin_id = adminId });
        var s = result.RootElement[0];
        sessionId = s.GetProperty("id").GetString();
        var code = s.GetProperty("code").GetString();
        sessionCode = code;
        blueToken = s.GetProperty("blue_token").GetString();
        redToken = s.GetProperty("red_token").GetString();
        RefreshLinks();
        CurrentSession.Text = SessionName.Text + "  ·  " + code;
        Log("Created session " + code);
        await LoadSession();
    });
    void CopyBlue_Click(object sender, RoutedEventArgs e) { if (blueLink != null) Clipboard.SetText(blueLink); else MessageBox.Show("Set the public website URL in Settings to copy an invite link."); }
    void CopyRed_Click(object sender, RoutedEventArgs e) { if (redLink != null) Clipboard.SetText(redLink); else MessageBox.Show("Set the public website URL in Settings to copy an invite link."); }
    PlayerEntry SelectedPlayer() => (BlueList.SelectedItem as PlayerEntry ?? RedList.SelectedItem as PlayerEntry)
        ?? throw new Exception("Select a player in either team list.");
    async void RemovePlayer_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        var player = SelectedPlayer();
        using var _ = await Request("PATCH", "/rest/v1/players?id=eq." + player.Id, new { removed_at = DateTimeOffset.UtcNow });
        Log("Removed " + player.Nickname);
        await LoadSession();
    });
    async void ApprovePlayer_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        var player = SelectedPlayer();
        using var _ = await Request("PATCH", "/rest/v1/players?id=eq." + player.Id, new { approved = true });
        Log("Approved " + player.Nickname);
        await LoadSession();
    });
    async void Lock_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
        await Update(new { connection_locked = !connectionsLocked }, connectionsLocked ? "New joins unlocked" : "New joins locked"));
    async void Regenerate_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        if (sessionId == null) throw new Exception("No active session.");
        var blue = Convert.ToHexString(RandomNumberGenerator.GetBytes(24)).ToLowerInvariant();
        var red = Convert.ToHexString(RandomNumberGenerator.GetBytes(24)).ToLowerInvariant();
        using var _ = await Request("PATCH", "/rest/v1/sessions?id=eq." + sessionId, new { blue_token = blue, red_token = red });
        blueToken = blue; redToken = red; RefreshLinks();
        Log("Invitation links regenerated");
    });
    void Settings_Click(object sender, RoutedEventArgs e)
    {
        var dialog = new SettingsWindow(url ?? "", key ?? "", site ?? "") { Owner = this };
        if (dialog.ShowDialog() != true) return;
        url = dialog.SupabaseUrl.TrimEnd('/'); key = dialog.PublishableKey; site = dialog.SiteUrl.TrimEnd('/');
        if (string.IsNullOrWhiteSpace(site)) site = null;
        RefreshLinks();
        var dir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "OWMixDraft");
        Directory.CreateDirectory(dir);
        File.WriteAllText(Path.Combine(dir, "appsettings.json"), JsonSerializer.Serialize(new { SupabaseUrl = url, SupabaseAnonKey = key, SiteUrl = site }));
        Connection.Text = "● Supabase configured";
    }
    void OpenSite_Click(object sender, RoutedEventArgs e) { if (site != null) Process.Start(new ProcessStartInfo(site) { UseShellExecute = true }); }
    void RefreshLinks()
    {
        blueLink = site == null || sessionCode == null || blueToken == null ? null : $"{site}/#/join/{sessionCode}/{blueToken}";
        redLink = site == null || sessionCode == null || redToken == null ? null : $"{site}/#/join/{sessionCode}/{redToken}";
    }
    async Task Update(object patch, string message)
    {
        if (sessionId == null) throw new Exception("Create a session first.");
        using var _ = await Request("PATCH", "/rest/v1/sessions?id=eq." + sessionId, patch);
        Log(message);
        await LoadSession();
    }
    async void Map_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        if (sessionId == null) throw new Exception("Create a session first.");
        using var _ = await Request("POST", "/rest/v1/rpc/start_map_vote", new { p_session = sessionId });
        Log("Map voting started");
        await LoadSession();
    });
    async void Heroes_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        if (sessionId == null) throw new Exception("Create a session first.");
        using var _ = await Request("POST", "/rest/v1/rpc/start_hero_vote", new { p_session = sessionId });
        Log("Hero voting started");
        await LoadSession();
    });
    async void Pause_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        if (paused) await Update(new { timer_paused = false, timer_remaining = (int?)null, timer_deadline = DateTimeOffset.UtcNow.AddSeconds(remaining) }, "Timer resumed");
        else await Update(new { timer_paused = true, timer_remaining = deadline.HasValue ? Math.Max(0, (int)Math.Ceiling((deadline.Value - DateTimeOffset.UtcNow).TotalSeconds)) : 0, timer_deadline = (DateTimeOffset?)null }, "Timer paused");
    });
    async void Finish_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        if (sessionId == null) throw new Exception("No active session.");
        using var current = await Request("GET", "/rest/v1/sessions?id=eq." + sessionId + "&select=phase");
        var phase = current.RootElement[0].GetProperty("phase").GetString();
        var operation = phase == "map_vote" ? "finish_map_vote" : phase == "hero_blind" ? "finish_hero_vote" : throw new Exception("No voting phase is active.");
        using var _ = await Request("POST", "/rest/v1/rpc/" + operation, new { p_session = sessionId });
        Log("Voting finished");
        await LoadSession();
    });
    async void Next_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        if (sessionId == null) throw new Exception("No active session.");
        using var result = await Request("GET", "/rest/v1/sessions?id=eq." + sessionId + "&select=match_number");
        var number = result.RootElement[0].GetProperty("match_number").GetInt32() + 1;
        await Update(new { match_number = number, phase = "waiting", phase_state = new { }, timer_deadline = (DateTimeOffset?)null, timer_remaining = (int?)null, timer_paused = false }, "Match #" + number);
    });
    async void End_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        await Update(new { active = false, phase = "ended", ended_at = DateTimeOffset.UtcNow }, "Session ended");
        sessionId = null; sessionCode = null; blueToken = null; redToken = null;
        blueLink = null; redLink = null;
        CurrentSession.Text = "Create or restore a session";
        Phase.Text = "ENDED";
        deadline = null; remaining = 0;
        BlueList.Items.Clear(); RedList.Items.Clear();
    });
    async void Delete_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        if (sessionId == null) throw new Exception("No active session.");
        using var _ = await Request("DELETE", "/rest/v1/sessions?id=eq." + sessionId);
        Log("Session deleted");
        sessionId = null; sessionCode = null; blueToken = null; redToken = null;
        blueLink = null; redLink = null;
        CurrentSession.Text = "Create or restore a session";
        Phase.Text = "";
        Timer.Text = "--:--";
        BlueList.Items.Clear(); RedList.Items.Clear();
    });
    async Task LoadSession()
    {
        if (sessionId == null) return;
        try
        {
            using var result = await Request("GET", "/rest/v1/sessions?id=eq." + sessionId + "&select=phase,timer_deadline,timer_remaining,timer_paused,connection_locked");
            if (result.RootElement.GetArrayLength() == 0) return;
            var s = result.RootElement[0];
            Phase.Text = s.GetProperty("phase").GetString()?.ToUpperInvariant();
            paused = s.GetProperty("timer_paused").GetBoolean();
            connectionsLocked = s.GetProperty("connection_locked").GetBoolean();
            LockButton.Content = connectionsLocked ? "Unlock New Joins" : "Lock New Joins";
            remaining = s.GetProperty("timer_remaining").ValueKind == JsonValueKind.Number ? s.GetProperty("timer_remaining").GetInt32() : 0;
            deadline = s.GetProperty("timer_deadline").ValueKind == JsonValueKind.String ? s.GetProperty("timer_deadline").GetDateTimeOffset() : null;
            using var roster = await Request("GET", "/rest/v1/players?session_id=eq." + sessionId + "&removed_at=is.null&select=id,nickname,side,approved");
            BlueList.Items.Clear(); RedList.Items.Clear();
            foreach (var p in roster.RootElement.EnumerateArray())
            {
                var entry = new PlayerEntry(p.GetProperty("id").GetString()!, p.GetProperty("nickname").GetString()!, p.GetProperty("approved").GetBoolean());
                if (p.GetProperty("side").GetString() == "blue") BlueList.Items.Add(entry);
                else RedList.Items.Add(entry);
            }
        }
        catch { Connection.Text = "● Connection error"; }
    }
    void RenderTimer()
    {
        var n = paused ? remaining : deadline.HasValue ? Math.Max(0, (int)Math.Ceiling((deadline.Value - DateTimeOffset.UtcNow).TotalSeconds)) : 0;
        Timer.Text = $"{n / 60:00}:{n % 60:00}";
    }
    void Log(string value) => History.Items.Insert(0, DateTime.Now.ToString("HH:mm:ss") + "  " + value);
}
