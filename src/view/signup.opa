module Signup {
  private client function form() {
    state pending = false
    state problem = ""

    function submit(_) {
      username = Dom.get_value(#signup_username)
      password = Dom.get_value(#signup_password)
      if (not(Crypto.Password.acceptable(password))) {
        problem := "Choose a password of 15 to 128 characters."
      } else if (password != Dom.get_value(#repeat_password)) {
        problem := "Your passwords do not match."
      } else if (not(pending)) {
        pending := true
        problem := ""
        result = Action.call(function() { User.register(username, Dom.get_value(#signup_email), password) })
        pending := false
        match (result) {
        case {failure:msg}: problem := msg
        case {success:msg}:
          Dom.clear_value(#signup_password)
          Dom.clear_value(#repeat_password)
          Dom.set_value(#signin_username, username)
          Dom.close_dialog(#signup)
          Dom.set_text(#notice, msg)
        }
      }
    }

    <form method="post" options:onsubmit="prevent_default" onsubmit={submit}>
      <header>
        <h2 id=#signup_title>Join Birdy</h2>
        <button type="button" command="close" commandfor="signup" aria-label="Close">×</button>
      </header>
      <label for="signup_username">Username</label>
      <input id=#signup_username name="username" autocomplete="username" required="required"
             pattern="[a-zA-Z0-9_\\-]+" maxlength="32" aria-describedby="username_help"/>
      <small id=#username_help>Use letters, numbers, dashes or underscores.</small>
      <label for="signup_email">Email</label>
      <input id=#signup_email type="email" name="email" autocomplete="email" required="required" maxlength="254"/>
      <label for="signup_password">Password</label>
      <input id=#signup_password type="password" name="password" autocomplete="new-password"
             required="required" maxlength="512" aria-describedby="password_help"/>
      <small id=#password_help>Use 15 to 128 characters.</small>
      <label for="repeat_password">Repeat password</label>
      <input id=#repeat_password type="password" name="repeat" autocomplete="new-password"
             required="required" maxlength="512"/>
      <p id=#signup_error role="alert">{problem}</p>
      <footer><button id=#create_account type="submit" disabled={pending}>Create account</button></footer>
    </form>
  }

  function modal_window_html() {
    <dialog id=#signup aria-labelledby="signup_title" onready={Dom.mount(form, _)}/>
  }

  #<Ifstatic:BIRDY_ACTIVATION_MAIL>
  private client function activate(username, _) {
    Dom.set_enabled(#activate_account, false)
    anchor = Client.Anchor.get_anchor()
    result = Action.check(function() {
      String.length(anchor) == 65 && User.activate_account(username, String.drop_left(1, anchor))
    }, "The activation link is invalid, expired or already used.")
    Client.Anchor.set_anchor("")
    message = match (result) {
    case {success}: "Account activated. Sign in to start messaging."
    case {failure:msg}: msg
    }
    Dom.set_text(#notice, message)
  }

  server function activation_page(username) {
    content =
      <section class="welcome">
        <h1>Birdy</h1>
        <p>Confirm your email address for @{username}.</p>
        <button id=#activate_account type="button" onclick={activate(username, _)}>Activate account</button>
      </section>
    Page.page_template("Account activation · Birdy", content, "")
  }
  #<End>
}
