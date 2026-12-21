using System.Net.Mail;
using System.Windows;

namespace OWMixDraft;

public partial class LoginWindow : Window
{
    public string Email { get; private set; } = "";
    public string Password { get; private set; } = "";
    public bool IsRegistration { get; private set; }
    public bool IsResend { get; private set; }

    public LoginWindow() => InitializeComponent();

    void ShowSignIn(object sender, RoutedEventArgs e)
    {
        RegisterForm.Visibility = Visibility.Collapsed;
        SignInForm.Visibility = Visibility.Visible;
        SignInTab.Background = System.Windows.Media.Brushes.SteelBlue;
        RegisterTab.Background = new System.Windows.Media.SolidColorBrush(System.Windows.Media.Color.FromRgb(40, 51, 64));
        SignInEmail.Focus();
    }

    void ShowRegister(object sender, RoutedEventArgs e)
    {
        SignInForm.Visibility = Visibility.Collapsed;
        RegisterForm.Visibility = Visibility.Visible;
        RegisterTab.Background = System.Windows.Media.Brushes.SteelBlue;
        SignInTab.Background = new System.Windows.Media.SolidColorBrush(System.Windows.Media.Color.FromRgb(40, 51, 64));
        RegisterEmail.Focus();
    }

    void SignIn(object sender, RoutedEventArgs e)
    {
        if (!ValidEmail(SignInEmail.Text) || string.IsNullOrEmpty(SignInPassword.Password))
        { MessageBox.Show("Enter a valid email address and password."); return; }
        Email = SignInEmail.Text.Trim();
        Password = SignInPassword.Password;
        DialogResult = true;
    }

    void Register(object sender, RoutedEventArgs e)
    {
        if (!ValidEmail(RegisterEmail.Text) || RegisterPassword.Password.Length < 6)
        { MessageBox.Show("Enter a valid email address and a password of at least 6 characters."); return; }
        if (RegisterPassword.Password != ConfirmPassword.Password)
        { MessageBox.Show("Passwords do not match."); return; }
        Email = RegisterEmail.Text.Trim();
        Password = RegisterPassword.Password;
        IsRegistration = true;
        DialogResult = true;
    }

    void Resend(object sender, RoutedEventArgs e)
    {
        if (!ValidEmail(SignInEmail.Text))
        { MessageBox.Show("Enter your email address first."); return; }
        Email = SignInEmail.Text.Trim();
        IsResend = true;
        DialogResult = true;
    }

    static bool ValidEmail(string value) => MailAddress.TryCreate(value.Trim(), out var address) && address.Address == value.Trim();
}
