module Signin {
  private client function form() {
    state pending = false
    state problem = ""

    function submit(_) {
      if (not(pending)) {
        pending := true
        problem := ""
        result = Action.call(function() { User.login(Dom.get_value(#signin_username), Dom.get_value(#signin_password)) })
        Dom.clear_value(#signin_password)
        pending := false
        match (result) {
        case {failure:msg}: problem := msg
        case {success}: Client.goto("/")
        }
      }
    }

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
      <p id=#signin_error role="alert">{problem}</p>
      <footer><button id=#login type="submit" disabled={pending}>Sign in</button></footer>
    </form>
  }

  function modal_window_html() {
    <dialog id=#signin aria-labelledby="signin_title" onready={Dom.mount(form, _)}/>
  }
}
