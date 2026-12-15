module Page {
  private server function page_template(title, content, message) {
    signed_in = User.get_logged_user()
    dialogs = match (signed_in) {
    case {guest}: Signin.modal_window_html() <+> Signup.modal_window_html()
    case {user: _}: MsgUI.modal_window_html()
    }
    head = <meta name="viewport" content="width=device-width, initial-scale=1"/>
    body =
      <header>{Topbar.html(signed_in)}</header>
      <main>
        <p id=#notice role="status">{message}</p>
        {content}
      </main>
      <>{dialogs}</>
    Resource.full_page(title, body, head, {success}, [])
  }

  server function welcome(message) {
    content =
      <section class="welcome">
        <h1>Birdy</h1>
        <p>Microblogging in 140 characters.<br/>Built with <a href="https://opalang.org/">Opa</a>.</p>
        <button type="button" command="show-modal" commandfor="signup">Sign up</button>
      </section>
    page_template("Birdy", content, message)
  }

  private function follow_button(target, following) {
    label = if (following) "Unfollow" else "Follow"
    <button id=#follow_action type="button" onclick={toggle(target, not(following), _)}>{label}</button>
  }

  private client function toggle(target, desired, _) {
    Dom.set_enabled(#follow_action, false)
    if (User.set_following(target, desired)) {
      #follow_btn = follow_button(target, desired)
    } else {
      Dom.set_enabled(#follow_action, true)
      Dom.set_text(#notice, "Could not update your follows. Please sign in again.")
    }
  }

  private server function msgs_page(msgs, title, target) {
    action = match (User.follow_state(target)) {
    case {none}: <></>
    case {some: following}: follow_button(target, following)
    }
    messages = DbSet.iterator(msgs)
    content =
      <header class="user-info">
        <h1>{title}</h1>
        <div id=#follow_btn>{action}</div>
      </header>
      <div id=#msgs>
        {if (Iter.is_empty(messages)) <p class="empty">No messages yet.</p>
         else <>{Iter.map(MsgUI.render, messages)}</>}
      </div>
    page_template("{title} · Birdy", content, "")
  }

  server function topic_page(topic) {
    msgs_page(Msg.msgs_for_topic(Topic.create(topic)), "#{topic}", ~{topic})
  }

  server function user_page(username) {
    match (User.with_username(username)) {
    case {some: user}: msgs_page(Msg.msgs_for_user(user), "@{username}", {author: username})
    case {none}: page_template("Unknown user · Birdy", <p>No user named @{username}.</p>, "")
    }
  }
}
