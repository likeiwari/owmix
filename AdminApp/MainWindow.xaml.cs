using System.Diagnostics;
using System.IO;
using System.Net.Http;
using System.Net.Http.Headers;
using System.Net.WebSockets;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Threading;

namespace OWMixDraft;
public partial class MainWindow : Window
{
    void Header_MouseLeftButtonDown(object sender, MouseButtonEventArgs e)
    {
        if (e.ClickCount == 2) WindowState = WindowState == WindowState.Maximized ? WindowState.Normal : WindowState.Maximized;
        else if (e.LeftButton == MouseButtonState.Pressed) DragMove();
    }
    void Minimize_Click(object sender, RoutedEventArgs e) => WindowState = WindowState.Minimized;
    void Maximize_Click(object sender, RoutedEventArgs e) => WindowState = WindowState == WindowState.Maximized ? WindowState.Normal : WindowState.Maximized;
    void Close_Click(object sender, RoutedEventArgs e) => Close();
    readonly HttpClient http = new();
    string? url = "https://akstadglucszaxyyazrm.supabase.co";
    string? key = "sb_publishable_D3C-708-6D4y5zaX1en6Sw_IwA5WDOx";
    string? site, jwt, adminId, sessionId, sessionCode, blueToken, redToken, blueLink, redLink;
    DateTimeOffset? deadline;
    int remaining;
    bool paused;
    bool connectionsLocked;
    bool competitiveActive;
    string? loadedSettingsSession;
    CancellationTokenSource? realtimeToken;
    string? realtimeSession;
    sealed record PlayerEntry(string Id, string Nickname, bool Approved, string? Role, bool Online)
    {
        public override string ToString() => (Online ? "● " : "○ ") + (Approved ? "" : "[PENDING] ") + Nickname + (Role == null ? "" : " · " + Role);
    }
    sealed record CatalogEntry(string Id, string Name, bool Enabled = true)
    {
        public override string ToString() => (Enabled ? "● " : "○ ") + Name;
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
        Connection.Text = url != null && key != null ? "● Supabase connected" : "● Configure Supabase";
        var timer = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(250) };
        timer.Tick += (_, _) => RenderTimer();
        timer.Start();
        var refresh = new DispatcherTimer { Interval = TimeSpan.FromSeconds(3) };
        refresh.Tick += async (_, _) => await LoadSession();
        refresh.Start();
        Closed += (_, _) => StopRealtime();
    }
    async Task<JsonDocument> Request(string method, string path, object? body = null)
    {
        if (url == null || key == null) throw new Exception("Set the Supabase URL and publishable key in Settings.");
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
    async Task Guard(Func<Task> work)
    {
        try { await work(); }
        catch (Exception ex)
        {
            var message = ex.Message.Any(c => c is >= '\u0400' and <= '\u04ff')
                ? "The server rejected this action. Check the current phase and your access, then try again."
                : ex.Message;
            MessageBox.Show(message, "OW Mix Draft", MessageBoxButton.OK, MessageBoxImage.Warning);
        }
    }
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
                    form.SetMessage("Email sent. Check your inbox and spam folder.", false);
                    return false;
                }
                if (form.IsRegistration)
                {
                    using var signup = await Request("POST", "/auth/v1/signup" + redirect, new { email = form.Email, password = form.Password });
                    if (!signup.RootElement.TryGetProperty("access_token", out var token) || token.ValueKind != JsonValueKind.String)
                    {
                        form.SwitchToSignIn("Confirm your account by email, then sign in. If you already have an account, use your password.");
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
            return "Cannot reach Supabase. Check your internet connection.";
        try
        {
            using var error = JsonDocument.Parse(ex.Message);
            var root = error.RootElement;
            var code = root.TryGetProperty("error_code", out var value) ? value.GetString() : "";
            return code switch
            {
                "invalid_credentials" => "Incorrect email or password. If you do not have an account, select Register.",
                "email_not_confirmed" => "Confirm your email. Resend the confirmation if needed.",
                "user_already_exists" => "An account with this email already exists. Sign in.",
                "signup_disabled" => "Registration is disabled in Supabase.",
                "email_address_invalid" => "Enter a valid email.",
                "weak_password" => "Choose a stronger password.",
                "over_email_send_rate_limit" => "Too many emails. Wait a few minutes.",
                "over_request_rate_limit" => "Too many attempts. Wait a few minutes.",
                _ => "Sign in failed. Check your details and try again."
            };
        }
        catch { return "Sign in failed. Check your details and try again."; }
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
        loadedSettingsSession = null;
        sessionCode = s.GetProperty("code").GetString();
        blueToken = s.GetProperty("blue_token").GetString();
        redToken = s.GetProperty("red_token").GetString();
        SessionName.Text = s.GetProperty("name").GetString() ?? "";
        CurrentSession.Text = SessionName.Text + "  ·  " + sessionCode;
        RefreshLinks();
        await LoadSession();
        Log("Session restored: " + sessionCode);
    }
    async void Create_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        await Login();
        if (jwt == null) return;
        var capacity = int.Parse((TeamSize.SelectedItem as ComboBoxItem)?.Tag?.ToString() ?? "6");
        using var result = await Request("POST", "/rest/v1/sessions?select=*", new { name = SessionName.Text.Trim(), admin_id = adminId, team_capacity = capacity });
        var s = result.RootElement[0];
        sessionId = s.GetProperty("id").GetString();
        loadedSettingsSession = null;
        ResetDraftSettingsInputs();
        var code = s.GetProperty("code").GetString();
        sessionCode = code;
        blueToken = s.GetProperty("blue_token").GetString();
        redToken = s.GetProperty("red_token").GetString();
        RefreshLinks();
        CurrentSession.Text = SessionName.Text + "  ·  " + code;
        Log("Session created: " + code);
        await LoadSession();
    });
    void CopyBlue_Click(object sender, RoutedEventArgs e) { if (blueLink != null) Clipboard.SetText(blueLink); else MessageBox.Show("Set the player site URL in Settings."); }
    void CopyRed_Click(object sender, RoutedEventArgs e) { if (redLink != null) Clipboard.SetText(redLink); else MessageBox.Show("Set the player site URL in Settings."); }
    PlayerEntry SelectedPlayer() => (BlueList.SelectedItem as PlayerEntry ?? RedList.SelectedItem as PlayerEntry)
        ?? throw new Exception("Select a player on either team.");
    async void RemovePlayer_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        var player = SelectedPlayer();
        using var _ = await Request("PATCH", "/rest/v1/players?id=eq." + player.Id, new { removed_at = DateTimeOffset.UtcNow });
        Log("Player removed: " + player.Nickname);
        await LoadSession();
    });
    async void ApprovePlayer_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        var player = SelectedPlayer();
        using var _ = await Request("PATCH", "/rest/v1/players?id=eq." + player.Id, new { approved = true });
        Log("Player approved: " + player.Nickname);
        await LoadSession();
    });
    async Task AssignRole(string role)
    {
        var player = SelectedPlayer();
        using var _ = await Request("PATCH", "/rest/v1/players?id=eq." + player.Id, new { assigned_role = role });
        Log(player.Nickname + " → " + role);
        await LoadSession();
    }
    async void AssignTank_Click(object sender, RoutedEventArgs e) => await Guard(async () => await AssignRole("Tank"));
    async void AssignDamage_Click(object sender, RoutedEventArgs e) => await Guard(async () => await AssignRole("Damage"));
    async void AssignSupport_Click(object sender, RoutedEventArgs e) => await Guard(async () => await AssignRole("Support"));
    async void Lock_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
        await Update(new { connection_locked = !connectionsLocked }, connectionsLocked ? "Joining unlocked" : "Joining locked"));
    async void Regenerate_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        if (sessionId == null) throw new Exception("No active session.");
        var blue = Convert.ToHexString(RandomNumberGenerator.GetBytes(24)).ToLowerInvariant();
        var red = Convert.ToHexString(RandomNumberGenerator.GetBytes(24)).ToLowerInvariant();
        using var _ = await Request("PATCH", "/rest/v1/sessions?id=eq." + sessionId, new { blue_token = blue, red_token = red });
        blueToken = blue; redToken = red; RefreshLinks();
        Log("Invite links regenerated");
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
        Connection.Text = "● Supabase connected";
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
        using var _ = await Request("POST", "/rest/v1/rpc/start_competitive_draft", new { p_session = sessionId, p_workflow = false, p_start = "MapVoting" });
        Log("Map voting started");
        await LoadSession();
    });
    async void Heroes_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        if (sessionId == null) throw new Exception("Create a session first.");
        using var _ = await Request("POST", "/rest/v1/rpc/start_competitive_draft", new { p_session = sessionId, p_workflow = false, p_start = "HeroBanVoting" });
        Log("Hero ban voting started");
        await LoadSession();
    });
    async Task SaveCompetitiveSettings()
    {
        if (sessionId == null) throw new Exception("Create a session.");
        static int Seconds(string value) => int.TryParse(value, out var n) && n >= 5 && n <= 300 ? n : throw new Exception("Enter a duration from 5 to 300 seconds.");
        if (!int.TryParse(PreferredPenalty.Text, out var penalty) || penalty < 0 || penalty > 10)
            throw new Exception("Penalty must be from 0 to 10.");
        if (!int.TryParse(LandslideThreshold.Text, out var landslide) || landslide < 1 || landslide > 12)
            throw new Exception("Landslide threshold must be from 1 to 12.");
        using var _ = await Request("POST", "/rest/v1/rpc/set_competitive_settings", new
        {
            p_session = sessionId,
            p_settings = new
            {
                mapSeconds = Seconds(MapSeconds.Text),
                preferredSeconds = Seconds(PreferredSeconds.Text),
                heroSeconds = Seconds(HeroSeconds.Text),
                resultSeconds = Seconds(ResultSeconds.Text),
                preferredPenalty = penalty,
                landslideThreshold = landslide,
                lobbyBan = LobbyBanToggle.IsChecked == true,
                recentMapExclusion = RecentMapsToggle.IsChecked == true,
                recentFallback = RecentFallbackToggle.IsChecked == true ? "relax_recent" : "error",
                mapPreferenceWeighting = PreferenceWeightToggle.IsChecked == true
            }
        });
    }
    async void SaveDraftSettings_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        await SaveCompetitiveSettings();
        Log("Rules saved");
        await LoadSession();
    });
    async void StartDraft_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        await SaveCompetitiveSettings();
        using var _ = await Request("POST", "/rest/v1/rpc/start_competitive_draft", new { p_session = sessionId, p_workflow = true, p_start = "MapVoting" });
        Log("Draft started");
        await LoadSession();
    });
    async Task ControlDraft(string action, int amount = 0, string? value = null)
    {
        if (sessionId == null) throw new Exception("Create a session.");
        using var _ = await Request("POST", "/rest/v1/rpc/control_competitive_draft", new { p_session = sessionId, p_action = action, p_amount = amount, p_value = value });
        await LoadSession();
    }
    async void RestartDraft_Click(object sender, RoutedEventArgs e) => await Guard(async () => await ControlDraft("restart"));
    async void ExtendDraft_Click(object sender, RoutedEventArgs e) => await Guard(async () => await ControlDraft("extend", 10));
    async void CancelDraft_Click(object sender, RoutedEventArgs e) => await Guard(async () => await ControlDraft("cancel"));
    async void OverrideMap_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        if (string.IsNullOrWhiteSpace(OverrideMapId.Text)) throw new Exception("Enter a map ID.");
        await ControlDraft("map_override", 0, OverrideMapId.Text.Trim());
    });
    async void OverrideHero_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        if (!int.TryParse(OverrideHeroSlot.Text, out var slot) || slot is < 1 or > 5) throw new Exception("Ban slot must be from 1 to 5.");
        await ControlDraft("hero_override", slot, string.IsNullOrWhiteSpace(OverrideHeroId.Text) ? null : OverrideHeroId.Text.Trim());
    });
    async Task SetCatalogEnabled(string kind, string id, bool enabled)
    {
        if (sessionId == null) throw new Exception("Create a session.");
        using var _ = await Request("POST", "/rest/v1/rpc/set_competitive_catalog_enabled", new { p_session = sessionId, p_kind = kind, p_id = id, p_enabled = enabled });
        Log((enabled ? "Enabled: " : "Disabled: ") + id);
        await LoadSession();
    }
    string SelectedCatalogId(ListBox list) => (list.SelectedItem as CatalogEntry)?.Id ?? throw new Exception("Select a list item.");
    string SelectedModeId() => (ModeCatalogList.SelectedItem as ComboBoxItem)?.Tag?.ToString() ?? throw new Exception("Select a mode.");
    async void EnableMap_Click(object sender, RoutedEventArgs e) => await Guard(async () => await SetCatalogEnabled("map", SelectedCatalogId(MapCatalogList), true));
    async void DisableMap_Click(object sender, RoutedEventArgs e) => await Guard(async () => await SetCatalogEnabled("map", SelectedCatalogId(MapCatalogList), false));
    async void EnableHero_Click(object sender, RoutedEventArgs e) => await Guard(async () => await SetCatalogEnabled("hero", SelectedCatalogId(HeroCatalogList), true));
    async void DisableHero_Click(object sender, RoutedEventArgs e) => await Guard(async () => await SetCatalogEnabled("hero", SelectedCatalogId(HeroCatalogList), false));
    async void EnableMode_Click(object sender, RoutedEventArgs e) => await Guard(async () => await SetCatalogEnabled("mode", SelectedModeId(), true));
    async void DisableMode_Click(object sender, RoutedEventArgs e) => await Guard(async () => await SetCatalogEnabled("mode", SelectedModeId(), false));
    async void Pause_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        if (competitiveActive) { await ControlDraft(paused ? "resume" : "pause"); return; }
        if (paused) await Update(new { timer_paused = false, timer_remaining = (int?)null, timer_deadline = DateTimeOffset.UtcNow.AddSeconds(remaining) }, "Timer resumed");
        else await Update(new { timer_paused = true, timer_remaining = deadline.HasValue ? Math.Max(0, (int)Math.Ceiling((deadline.Value - DateTimeOffset.UtcNow).TotalSeconds)) : 0, timer_deadline = (DateTimeOffset?)null }, "Timer paused");
    });
    async void Finish_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        if (competitiveActive) { await ControlDraft("skip"); return; }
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
        competitiveActive = false;
        DraftInfo.Text = "Waiting for the next draft";
        DraftDetails.Items.Clear();
        Phase.Text = "WAITING";
        deadline = null;
        remaining = 0;
    });
    async void End_Click(object sender, RoutedEventArgs e) => await Guard(async () =>
    {
        await Update(new { active = false, phase = "ended", ended_at = DateTimeOffset.UtcNow }, "Session ended");
        sessionId = null; sessionCode = null; blueToken = null; redToken = null;
        StopRealtime();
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
        StopRealtime();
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
            using var result = await Request("GET", "/rest/v1/sessions?id=eq." + sessionId + "&select=phase,timer_deadline,timer_remaining,timer_paused,connection_locked,match_number");
            if (result.RootElement.GetArrayLength() == 0) return;
            EnsureRealtime();
            var s = result.RootElement[0];
            competitiveActive = false;
            DraftInfo.Text = "Waiting for draft";
            DraftDetails.Items.Clear();
            Phase.Text = s.GetProperty("phase").GetString()?.ToUpperInvariant();
            paused = s.GetProperty("timer_paused").GetBoolean();
            connectionsLocked = s.GetProperty("connection_locked").GetBoolean();
            LockButton.Content = connectionsLocked ? "Unlock Join" : "Lock Join";
            remaining = s.GetProperty("timer_remaining").ValueKind == JsonValueKind.Number ? s.GetProperty("timer_remaining").GetInt32() : 0;
            deadline = s.GetProperty("timer_deadline").ValueKind == JsonValueKind.String ? s.GetProperty("timer_deadline").GetDateTimeOffset() : null;
            using var roster = await Request("GET", "/rest/v1/players?session_id=eq." + sessionId + "&removed_at=is.null&select=id,nickname,side,approved,assigned_role,last_seen");
            BlueList.Items.Clear(); RedList.Items.Clear();
            foreach (var p in roster.RootElement.EnumerateArray())
            {
                var entry = new PlayerEntry(p.GetProperty("id").GetString()!, p.GetProperty("nickname").GetString()!, p.GetProperty("approved").GetBoolean(), p.GetProperty("assigned_role").ValueKind == JsonValueKind.String ? p.GetProperty("assigned_role").GetString() : null, DateTimeOffset.UtcNow - p.GetProperty("last_seen").GetDateTimeOffset() < TimeSpan.FromSeconds(35));
                if (p.GetProperty("side").GetString() == "blue") BlueList.Items.Add(entry);
                else RedList.Items.Add(entry);
            }
            if (MapCatalogList.Items.Count == 0)
            {
                using var maps = await Request("GET", "/rest/v1/map_catalog?select=id,name_en&competitive_eligible=eq.true&order=name_en");
                foreach (var item in maps.RootElement.EnumerateArray())
                    MapCatalogList.Items.Add(new CatalogEntry(item.GetProperty("id").GetString()!, item.GetProperty("name_en").GetString()!));
                using var heroes = await Request("GET", "/rest/v1/hero_catalog?select=id,name_en&competitive_eligible=eq.true&order=name_en");
                foreach (var item in heroes.RootElement.EnumerateArray())
                    HeroCatalogList.Items.Add(new CatalogEntry(item.GetProperty("id").GetString()!, item.GetProperty("name_en").GetString()!));
            }
            try
            {
                using var draftResponse = await Request("POST", "/rest/v1/rpc/competitive_snapshot", new { p_session = sessionId });
                var snapshot = draftResponse.RootElement;
                if (snapshot.ValueKind == JsonValueKind.Object && snapshot.TryGetProperty("draft", out var draft)
                    && draft.ValueKind == JsonValueKind.Object && draft.GetProperty("match_number").GetInt32() == s.GetProperty("match_number").GetInt32())
                {
                    var draftPhase = draft.GetProperty("phase").GetString() ?? "Waiting";
                    var draftSettings = draft.GetProperty("settings");
                    if (loadedSettingsSession != sessionId)
                    {
                        ApplyDraftSettings(draftSettings);
                        loadedSettingsSession = sessionId;
                    }
                    RefreshCatalogState(MapCatalogList, draftSettings, "disabledMaps");
                    RefreshCatalogState(HeroCatalogList, draftSettings, "disabledHeroes");
                    Phase.Text = DraftPhaseLabel(draftPhase);
                    competitiveActive = draftPhase is "MapVoting" or "MapResult" or "PreferredHeroSelection" or "HeroBanVoting" or "HeroBanResult";
                    var draftDeadline = draft.GetProperty("deadline");
                    deadline = draftDeadline.ValueKind == JsonValueKind.String ? draftDeadline.GetDateTimeOffset() : null;
                    var pauseValue = draft.GetProperty("paused_remaining");
                    paused = pauseValue.ValueKind == JsonValueKind.Number;
                    remaining = paused ? pauseValue.GetInt32() : 0;
                    DraftInfo.Text = $"{DraftPhaseLabel(draftPhase)}  ·  Ready: {snapshot.GetProperty("readyCount").GetInt32()} / {BlueList.Items.Count + RedList.Items.Count}";
                    DraftDetails.Items.Clear();
                    var state = draft.GetProperty("state");
                    if (state.TryGetProperty("candidates", out var candidates) && candidates.ValueKind == JsonValueKind.Array)
                        DraftDetails.Items.Add("Maps: " + string.Join(" · ", candidates.EnumerateArray().Select(x => x.GetString())));
                    if (snapshot.TryGetProperty("mapVotes", out var mapVotes) && mapVotes.ValueKind == JsonValueKind.Object && draftPhase == "MapVoting")
                        DraftDetails.Items.Add("Map votes: " + string.Join(" · ", mapVotes.EnumerateObject().Select(x => x.Name + " " + x.Value.GetInt32())));
                    if (state.TryGetProperty("mapWinner", out var winner)) DraftDetails.Items.Add("Selected map: " + winner.GetString());
                    if (draftPhase is "HeroBanResult" or "DraftCompleted")
                    {
                        if (state.TryGetProperty("heroBans", out var bans) && bans.ValueKind == JsonValueKind.Array)
                            foreach (var ban in bans.EnumerateArray()) DraftDetails.Items.Add($"Ban #{ban.GetProperty("slot").GetInt32()} · {ban.GetProperty("side").GetString()}: {(ban.GetProperty("heroId").ValueKind == JsonValueKind.String ? ban.GetProperty("heroId").GetString() : "—")}");
                        if (state.TryGetProperty("lobbyBan", out var lobbyBan) && lobbyBan.ValueKind == JsonValueKind.Object)
                            DraftDetails.Items.Add("Lobby Ban: " + lobbyBan.GetProperty("heroId").GetString());
                    }
                    if (snapshot.TryGetProperty("alliedBallots", out var ballots) && ballots.ValueKind == JsonValueKind.Array && draftPhase == "HeroBanVoting")
                    {
                        var scores = new Dictionary<(string Side, string Hero), int>();
                        foreach (var ballot in ballots.EnumerateArray())
                        {
                            DraftDetails.Items.Add(ballot.GetProperty("nickname").GetString() + ": " + string.Join(" → ", ballot.GetProperty("picks").EnumerateArray().Select(x => x.GetString())));
                            var side = BlueList.Items.Cast<PlayerEntry>().Any(x => x.Id == ballot.GetProperty("playerId").GetString()) ? "Blue" : "Red";
                            var index = 0;
                            foreach (var pick in ballot.GetProperty("picks").EnumerateArray())
                            {
                                var key = (side, pick.GetString()!);
                                scores[key] = scores.GetValueOrDefault(key) + new[] { 7, 5, 3 }[index++];
                            }
                        }
                        if (snapshot.TryGetProperty("alliedPreferred", out var preferred) && preferred.ValueKind == JsonValueKind.Array)
                        {
                            var penalty = draftSettings.TryGetProperty("preferredPenalty", out var penaltyValue) ? penaltyValue.GetInt32() : 5;
                            foreach (var item in preferred.EnumerateArray())
                            {
                                if (item.GetProperty("heroId").ValueKind != JsonValueKind.String) continue;
                                var side = BlueList.Items.Cast<PlayerEntry>().Any(x => x.Id == item.GetProperty("playerId").GetString()) ? "Blue" : "Red";
                                var key = (side, item.GetProperty("heroId").GetString()!);
                                scores[key] = scores.GetValueOrDefault(key) - penalty;
                            }
                        }
                        foreach (var score in scores.OrderByDescending(x => x.Value).Take(12))
                            DraftDetails.Items.Add($"{score.Key.Side} · {score.Key.Hero}: {score.Value}");
                    }
                }
            }
            catch { DraftInfo.Text = "Draft unavailable. Check migrations 008–010."; }
        }
        catch { Connection.Text = "● Connection error"; }
    }
    static string DraftPhaseLabel(string phase) => phase switch
    {
        "Waiting" => "Waiting", "MapVoting" => "Map Voting", "MapResult" => "Map Selected",
        "PreferredHeroSelection" => "Preferred Hero Selection", "HeroBanVoting" => "Hero Ban Voting",
        "HeroBanResult" => "Hero Bans Revealed", "DraftCompleted" => "Match Ready", "Cancelled" => "Draft Cancelled",
        _ => phase
    };
    void ResetDraftSettingsInputs()
    {
        MapSeconds.Text = "20"; PreferredSeconds.Text = "5"; HeroSeconds.Text = "15"; ResultSeconds.Text = "5";
        PreferredPenalty.Text = "5"; LandslideThreshold.Text = "7";
        LobbyBanToggle.IsChecked = true; RecentMapsToggle.IsChecked = true; RecentFallbackToggle.IsChecked = false;
        PreferenceWeightToggle.IsChecked = true;
    }
    void ApplyDraftSettings(JsonElement settings)
    {
        string Number(string key, string fallback) => settings.TryGetProperty(key, out var value) && value.ValueKind == JsonValueKind.Number ? value.GetInt32().ToString() : fallback;
        bool Boolean(string key, bool fallback) => settings.TryGetProperty(key, out var value) && value.ValueKind is JsonValueKind.True or JsonValueKind.False ? value.GetBoolean() : fallback;
        MapSeconds.Text = Number("mapSeconds", "20"); PreferredSeconds.Text = Number("preferredSeconds", "5");
        HeroSeconds.Text = Number("heroSeconds", "15"); ResultSeconds.Text = Number("resultSeconds", "5");
        PreferredPenalty.Text = Number("preferredPenalty", "5"); LandslideThreshold.Text = Number("landslideThreshold", "7");
        LobbyBanToggle.IsChecked = Boolean("lobbyBan", true); RecentMapsToggle.IsChecked = Boolean("recentMapExclusion", true);
        PreferenceWeightToggle.IsChecked = Boolean("mapPreferenceWeighting", true);
        RecentFallbackToggle.IsChecked = settings.TryGetProperty("recentFallback", out var fallback) && fallback.GetString() == "relax_recent";
    }
    static void RefreshCatalogState(ListBox list, JsonElement settings, string key)
    {
        var disabled = settings.TryGetProperty(key, out var values) && values.ValueKind == JsonValueKind.Array
            ? values.EnumerateArray().Select(x => x.GetString()).Where(x => x != null).ToHashSet()
            : new HashSet<string?>();
        var selectedId = (list.SelectedItem as CatalogEntry)?.Id;
        for (var i = 0; i < list.Items.Count; i++)
        {
            if (list.Items[i] is not CatalogEntry item || item.Enabled == !disabled.Contains(item.Id)) continue;
            list.Items[i] = item with { Enabled = !disabled.Contains(item.Id) };
        }
        if (selectedId != null) list.SelectedItem = list.Items.Cast<CatalogEntry>().FirstOrDefault(x => x.Id == selectedId);
    }
    void RenderTimer()
    {
        var n = paused ? remaining : deadline.HasValue ? Math.Max(0, (int)Math.Ceiling((deadline.Value - DateTimeOffset.UtcNow).TotalSeconds)) : 0;
        Timer.Text = $"{n / 60:00}:{n % 60:00}";
    }
    void Log(string value) => History.Items.Insert(0, DateTime.Now.ToString("HH:mm:ss") + "  " + value);
    void StopRealtime()
    {
        realtimeToken?.Cancel();
        realtimeToken?.Dispose();
        realtimeToken = null;
        realtimeSession = null;
    }
    void EnsureRealtime()
    {
        if (sessionId == null || jwt == null || url == null || key == null) return;
        if (realtimeSession == sessionId && realtimeToken != null) return;
        StopRealtime();
        realtimeSession = sessionId;
        realtimeToken = new CancellationTokenSource();
        _ = RealtimeLoop(sessionId, realtimeToken.Token);
    }
    async Task RealtimeLoop(string sid, CancellationToken token)
    {
        while (!token.IsCancellationRequested)
        {
            try
            {
                using var socket = new ClientWebSocket();
                socket.Options.SetRequestHeader("Authorization", "Bearer " + jwt);
                var websocketUrl = url!.Replace("https://", "wss://") + "/realtime/v1/websocket?apikey=" + Uri.EscapeDataString(key!) + "&vsn=1.0.0";
                await socket.ConnectAsync(new Uri(websocketUrl), token);
                var topic = "realtime:admin-" + sid;
                await SendRealtime(socket, new
                {
                    topic,
                    @event = "phx_join",
                    payload = new
                    {
                        config = new
                        {
                            postgres_changes = new object[]
                            {
                                new { @event = "*", schema = "public", table = "competitive_drafts", filter = "session_id=eq." + sid },
                                new { @event = "*", schema = "public", table = "players", filter = "session_id=eq." + sid }
                            }
                        },
                        access_token = jwt
                    },
                    @ref = "1"
                }, token);
                using var heartbeat = new PeriodicTimer(TimeSpan.FromSeconds(25));
                var heartbeatTask = Task.Run(async () =>
                {
                    var reference = 2;
                    try
                    {
                        while (await heartbeat.WaitForNextTickAsync(token))
                            await SendRealtime(socket, new { topic = "phoenix", @event = "heartbeat", payload = new { }, @ref = (reference++).ToString() }, token);
                    }
                    catch (OperationCanceledException) { }
                }, token);
                var buffer = new byte[16384];
                while (socket.State == WebSocketState.Open && !token.IsCancellationRequested)
                {
                    using var message = new MemoryStream();
                    WebSocketReceiveResult result;
                    do
                    {
                        result = await socket.ReceiveAsync(new ArraySegment<byte>(buffer), token);
                        if (result.MessageType == WebSocketMessageType.Close) break;
                        message.Write(buffer, 0, result.Count);
                    } while (!result.EndOfMessage);
                    if (result.MessageType == WebSocketMessageType.Close) break;
                    if (Encoding.UTF8.GetString(message.ToArray()).Contains("\"event\":\"postgres_changes\"", StringComparison.Ordinal))
                        _ = Dispatcher.BeginInvoke(new Action(async () => await LoadSession()));
                }
                heartbeat.Dispose();
                try { await heartbeatTask.WaitAsync(TimeSpan.FromSeconds(1)); } catch { }
            }
            catch (OperationCanceledException) { break; }
            catch { /* The polling path remains active while Realtime reconnects. */ }
            try { await Task.Delay(TimeSpan.FromSeconds(3), token); } catch (OperationCanceledException) { break; }
        }
    }
    static Task SendRealtime(ClientWebSocket socket, object payload, CancellationToken token)
    {
        var bytes = Encoding.UTF8.GetBytes(JsonSerializer.Serialize(payload));
        return socket.SendAsync(bytes.AsMemory(), WebSocketMessageType.Text, true, token).AsTask();
    }
}
