module MsgUI {
  private function render_segment(Msg.segment seg) {
    match (seg) {
    case ~{user}: <a class="ref-user" href="/user/{user}">@{user}</a>
    case ~{topic}: <a class="ref-topic" href="/topic/{topic}">#{topic}</a>
    case ~{link}: <a href={link} rel="ugc noreferrer">{Uri.to_string(link)}</a>
    case ~{text}: <>{text}</>
    }
  }

  function xhtml render(Msg.t msg) {
    author = User.get_name(Msg.get_author(msg))
    <article>
      <header>
        <strong><a href="/user/{author}">@{author}</a></strong>
        <small>{Date.to_string(Msg.get_created_at(msg))}</small>
      </header>
      <p>{List.map(render_segment, Msg.analyze(msg))}</p>
    </article>
  }

  private client function update_preview(_) {
    text = Dom.get_value(#input_box)
    left = Msg.max_length - String.length(text)
    Dom.set_enabled(#submit_btn, Msg.valid(text))
    Dom.set_text(#chars_left, "{left} characters left")
    if (left < 0) {
      Dom.add_class(#chars_left, "over")
      Dom.set_text(#preview_content, "Shorten your message to see a preview.")
    } else {
      Dom.remove_class(#chars_left, "over")
      #preview_content = List.map(render_segment, Msg.analyze_content(text))
    }
  }

  private client function submit(_) {
    content = Dom.get_value(#input_box)
    if (Msg.valid(content)) {
      Dom.set_enabled(#submit_btn, false)
      result = Action.check(function() { Msg.store(content) }, "Could not post. Check that you are signed in.")
      match (result) {
      case {success}:
        Dom.close_dialog(#msgbox)
        Client.reload()
      case {failure:message}:
        Dom.set_text(#post_error, message)
        Dom.set_enabled(#submit_btn, true)
      }
    }
  }

  function modal_window_html() {
    <dialog id=#msgbox aria-labelledby="compose_title">
      <form method="post" options:onsubmit="prevent_default" onsubmit={submit}>
        <header>
          <h2 id=#compose_title>New message</h2>
          <button type="button" command="close" commandfor="msgbox" aria-label="Close">×</button>
        </header>
        <label for="input_box">What's on your mind?</label>
        <textarea id=#input_box rows="4" required="required" oninput={update_preview}
                  aria-describedby="chars_left"></textarea>
        <section>
          <h3>Preview</h3>
          <p id=#preview_content></p>
        </section>
        <p id=#post_error role="alert"></p>
        <footer>
          <output for="input_box" id=#chars_left>{Msg.max_length} characters left</output>
          <button id=#submit_btn type="submit" disabled="disabled">Post</button>
        </footer>
      </form>
    </dialog>
  }
}
