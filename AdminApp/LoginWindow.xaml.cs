using System.Net.Mail;
using System.Windows;

namespace OWMixDraft;

public partial class LoginWindow : Window
{
    public string Email { get; private set; } = "";
    public string Password { get; private set; } = "";
    public bool IsRegistration { get; private set; }
    public bool IsResend { get; private set; }
    public Func<LoginWindow, Task<bool>>? Submit { get; set; }
    bool busy;

    public LoginWindow() => InitializeComponent();
    public void OpenRegistration() => ShowRegister(this, new RoutedEventArgs());

    void ShowSignIn(object sender, RoutedEventArgs e)
    {
        RegisterForm.Visibility = Visibility.Collapsed;
        SignInForm.Visibility = Visibility.Visible;
        RegisterAction.Visibility = Visibility.Collapsed;
        SignInAction.Visibility = Visibility.Visible;
        SignInTab.Background = (System.Windows.Media.Brush)Application.Current.Resources["Accent"];
        SignInTab.Foreground = System.Windows.Media.Brushes.Black;
        RegisterTab.Background = new System.Windows.Media.SolidColorBrush(System.Windows.Media.Color.FromRgb(40, 51, 64));
        RegisterTab.Foreground = System.Windows.Media.Brushes.White;
        SignInEmail.Focus();
    }
    public void SwitchToSignIn(string message)
    {
        SignInEmail.Text = Email;
        ShowSignIn(this, new RoutedEventArgs());
        SetMessage(message, false);
    }
    public void SetMessage(string message, bool error = true)
    {
        StatusText.Text = message;
        StatusText.Foreground = new System.Windows.Media.SolidColorBrush(
            error ? System.Windows.Media.Color.FromRgb(255, 133, 143) : System.Windows.Media.Color.FromRgb(120, 214, 169));
    }

    void ShowRegister(object sender, RoutedEventArgs e)
    {
        SignInForm.Visibility = Visibility.Collapsed;
        RegisterForm.Visibility = Visibility.Visible;
        SignInAction.Visibility = Visibility.Collapsed;
        RegisterAction.Visibility = Visibility.Visible;
        RegisterTab.Background = (System.Windows.Media.Brush)Application.Current.Resources["Accent"];
        RegisterTab.Foreground = System.Windows.Media.Brushes.Black;
        SignInTab.Background = new System.Windows.Media.SolidColorBrush(System.Windows.Media.Color.FromRgb(40, 51, 64));
        SignInTab.Foreground = System.Windows.Media.Brushes.White;
        RegisterEmail.Focus();
    }

    async void SignIn(object sender, RoutedEventArgs e)
    {
        if (!ValidEmail(SignInEmail.Text) || string.IsNullOrEmpty(SignInPassword.Password))
        { SetMessage("Enter a valid email and password."); return; }
        Email = SignInEmail.Text.Trim();
        Password = SignInPassword.Password;
        IsRegistration = false;
        IsResend = false;
        await SubmitAttempt();
    }

    async void Register(object sender, RoutedEventArgs e)
    {
        if (!ValidEmail(RegisterEmail.Text) || RegisterPassword.Password.Length < 6)
        { SetMessage("Enter a valid email and a password of at least 6 characters."); return; }
        if (RegisterPassword.Password != ConfirmPassword.Password)
        { SetMessage("Passwords do not match."); return; }
        Email = RegisterEmail.Text.Trim();
        Password = RegisterPassword.Password;
        IsRegistration = true;
        IsResend = false;
        await SubmitAttempt();
    }

    async void Resend(object sender, RoutedEventArgs e)
    {
        if (!ValidEmail(SignInEmail.Text))
        { SetMessage("Enter your email first."); return; }
        Email = SignInEmail.Text.Trim();
        IsRegistration = false;
        IsResend = true;
        await SubmitAttempt();
    }
    async Task SubmitAttempt()
    {
        if (busy || Submit == null) return;
        busy = true;
        SignInForm.IsEnabled = false;
        RegisterForm.IsEnabled = false;
        SignInAction.IsEnabled = false;
        RegisterAction.IsEnabled = false;
        SetMessage("Connecting…", false);
        try
        {
            if (await Submit(this)) DialogResult = true;
        }
        catch
        {
            SetMessage("Cannot connect. Check your internet connection.");
        }
        finally
        {
            busy = false;
            SignInForm.IsEnabled = true;
            RegisterForm.IsEnabled = true;
            SignInAction.IsEnabled = true;
            RegisterAction.IsEnabled = true;
        }
    }

    static bool ValidEmail(string value) => MailAddress.TryCreate(value.Trim(), out var address) && address.Address == value.Trim();
}
