using System.Windows;
namespace OWMixDraft;
public partial class LoginWindow : Window
{
    public string Email => Mail.Text.Trim();
    public string Password => Pass.Password;
    public bool IsRegistration { get; private set; }
    public LoginWindow() { InitializeComponent(); }
    void Go(object sender, RoutedEventArgs e) => Submit(false);
    void Register(object sender, RoutedEventArgs e) => Submit(true);
    void Submit(bool register)
    {
        if (string.IsNullOrWhiteSpace(Email) || Password.Length < 6)
        { MessageBox.Show("Enter an email address and a password of at least 6 characters."); return; }
        IsRegistration = register;
        DialogResult = true;
    }
}
