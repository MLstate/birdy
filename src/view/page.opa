module Action {
  // Leave application outcomes intact. A lost reply can follow a commit.
  client function call(work) {
    match (PageClient.attempt(work)) {
    case {success:result}: result
    case {failure:{status:401}}: {failure:"Sign in again to continue."}
    case {failure:{status:403}}: {failure:"This action is unavailable."}
    case {failure:{status:413}}: {failure:"The request is too large."}
    case {failure:{status:429}}: {failure:"Please wait a minute and try again."}
    case {failure:_}: {failure:"Could not confirm the result. Reload before trying again."}
    }
  }

  client function check(work, denied) {
    call(function() { if (work()) {{success}} else {failure:denied} })
  }
}

module Page {
  server function page_template(title, content, message) {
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

  private client function follow_button(target, initial) {
    state following = initial
    state pending = false
    state problem = ""

    function toggle(_) {
      if (not(pending)) {
        desired = not(following)
        pending := true
        problem := ""
        result = Action.check(function() { User.set_following(target, desired) }, "Could not update your follows.")
        match (result) {
        case {success}: following := desired
        case {failure:message}: problem := message
        }
        pending := false
      }
    }
    <button type="button" disabled={pending} onclick={toggle}>
      {if (following) "Unfollow" else "Follow"}
    </button>
    <small role="alert">{problem}</small>
  }

  private server function msgs_page(msgs, title, target) {
    action = match (User.follow_state(target)) {
    case {none}: <></>
    case {some:following}:
      <div id=#follow_btn onready={Dom.mount(function() { follow_button(target, following) }, _)}/>
    }
    messages = DbSet.iterator(msgs)
    content =
      <header class="user-info">
        <h1>{title}</h1>
        {action}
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
