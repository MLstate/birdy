module Signin {
  private client function submit(_) {
    Dom.set_enabled(#login, false)
    Dom.set_text(#signin_error, "")
    result = Action.call(function() { User.login(Dom.get_value(#signin_username), Dom.get_value(#signin_password)) })
    Dom.clear_value(#signin_password)
    Dom.set_enabled(#login, true)
    match (result) {
    case {failure: msg}: Dom.set_text(#signin_error, msg)
    case {success}: Client.goto("/")
    }
  }

  function modal_window_html() {
    <dialog id=#signin aria-labelledby="signin_title">
      <form method="post" options:onsubmit="prevent_default" onsubmit={submit}>
        <header>
          <h2 id=#signin_title>Sign in</h2>
          <button type="button" command="close" commandfor="signin" aria-label="Close">×</button>
        </header>
        <label for="signin_username">Username</label>
        <input id=#signin_username name="username" autocomplete="username" required="required" maxlength="32"/>
        <label for="signin_password">Password</label>
        <input id=#signin_password type="password" name="password" autocomplete="current-password"
               required="required" maxlength="512"/>
        <p id=#signin_error role="alert"></p>
        <footer><button id=#login type="submit">Sign in</button></footer>
      </form>
    </dialog>
  }
}
