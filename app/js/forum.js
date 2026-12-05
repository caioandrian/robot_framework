// Fórum: tempo real (notificações, "digitando...", likes).
// Usuário logado = Ana. Respostas de outras pessoas nos posts dela geram notificação.
const Forum = {
  typingTimer: null,
  lastTypingAt: 0,

  author() {
    return $('forum-author').value;
  },

  createPost(title) {
    if (!title.trim()) return;
    Bus.publish('PostCreated', { postId: uid('post'), title, author: this.author() });
  },

  reply(postId, text) {
    if (!text.trim()) return;
    Bus.publish('ReplyAdded', { postId, replyId: uid('reply'), author: this.author(), text });
  },

  toggleLike(postId) {
    Bus.publish('LikeToggled', { postId });
  },

  typing() {
    const now = Date.now();
    if (now - this.lastTypingAt < 500) return; // throttle
    this.lastTypingAt = now;
    Bus.publish('UserTyping', { user: this.author() });
  },

  render(s) {
    $('notif-badge').textContent = s.notifications;
    const typing = $('typing');
    typing.textContent = s.typing ? `${s.typing} está digitando...` : '';
    typing.hidden = !s.typing;
    section('posts', s.posts, $('posts'), (posts) =>
      posts.map((p) => `
        <article class="card post" data-test="post-${p.id}">
          <h4 data-test="post-title-${p.id}">${p.title}</h4><p class="muted" data-test="post-author-${p.id}">por ${p.author}</p>
          <button data-action="like" data-id="${p.id}" data-test="like-${p.id}" aria-pressed="${p.liked}">❤ ${p.likes}</button>
          <ul data-test="replies-${p.id}">${p.replies.map((r) => `<li><strong>${r.author}:</strong> ${r.text}</li>`).join('')}</ul>
          <div class="row">
            <input class="reply-input" data-id="${p.id}" data-test="reply-input-${p.id}" placeholder="Responder..." />
            <button data-action="reply" data-id="${p.id}" data-test="reply-btn-${p.id}">Responder</button>
          </div>
        </article>`).join(''));
  },
};

Bus.subscribe('PostCreated', (e) => {
  const { postId, title, author } = e.payload;
  Store.update((s) => s.posts.push({ id: postId, title, author, replies: [], likes: 0, liked: false }));
});

Bus.subscribe('ReplyAdded', (e) => {
  const { postId, replyId, author, text } = e.payload;
  Store.update((s) => {
    s.posts.find((p) => p.id === postId).replies.push({ id: replyId, author, text });
    s.typing = null;
  });
});

// Serviço de notificação: consome ReplyAdded e decide se notifica.
Bus.subscribe('ReplyAdded', (e) => {
  const post = Store.get().posts.find((p) => p.id === e.payload.postId);
  if (post.author === e.payload.author) return emit(e, 'NotificationSkipped', { reason: 'autor respondeu o próprio post' });
  emit(e, 'NotificationRaised', { to: post.author, postId: post.id });
});

Bus.subscribe('NotificationRaised', (e) => {
  Store.update((s) => { if (e.payload.to === s.currentUser) s.notifications++; });
});

Bus.subscribe('LikeToggled', (e) => {
  Store.update((s) => {
    const p = s.posts.find((x) => x.id === e.payload.postId);
    p.liked = !p.liked;
    p.likes += p.liked ? 1 : -1;
  });
});

Bus.subscribe('UserTyping', (e) => {
  Store.update((s) => (s.typing = e.payload.user));
  clearTimeout(Forum.typingTimer);
  Forum.typingTimer = setTimeout(() => Store.update((s) => (s.typing = null)), 1500);
});
