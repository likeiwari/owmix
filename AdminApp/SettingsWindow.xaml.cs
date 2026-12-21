using System.Windows;
namespace OWMixDraft;
public partial class SettingsWindow : Window
{
    public string SupabaseUrl => UrlBox.Text.Trim();
    public string PublishableKey => KeyBox.Text.Trim();
    public string SiteUrl => SiteBox.Text.Trim();
    public SettingsWindow(string url, string key, string site) { InitializeComponent(); UrlBox.Text=url; KeyBox.Text=key; SiteBox.Text=site; }
    void Save(object sender, RoutedEventArgs e)
    {
        if (!Uri.TryCreate(SupabaseUrl, UriKind.Absolute, out var u) || u.Scheme != "https" ||
            (!string.IsNullOrWhiteSpace(SiteUrl) && (!Uri.TryCreate(SiteUrl, UriKind.Absolute, out var s) || s.Scheme != "https")) || string.IsNullOrWhiteSpace(PublishableKey))
        { MessageBox.Show("Введите правильный HTTPS-адрес Supabase и публичный ключ. Адрес сайта можно указать позже."); return; }
        DialogResult=true;
    }
}
