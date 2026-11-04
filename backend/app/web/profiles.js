// Household profiles: local selection, server-owned history, no passwords.
const $ = id => document.getElementById(id);
export const avatarNames = ["ember", "ocean", "iris", "forest", "sunset", "slate"];
let active = null, profiles = [], manage = false, editing = null, chosenAvatar = "ember", select;
export const getActiveProfile = () => active;
export const profileName = id => profiles.find(p => p.id === id)?.name || `Profile ${id}`;
export const getProfileId = () => active?.id || 1;
const art = avatar => `/web/assets/profiles/${avatarNames.includes(avatar) ? avatar : "ember"}.png`;
const remember = id => { try { localStorage.setItem("gravyflix.profile", String(id)); } catch {} };
const remembered = () => { try { return Number(localStorage.getItem("gravyflix.profile")) || 1; } catch { return 1; } };
async function request(path = "", body, method = "POST") {
  const response = await fetch("/api/profiles" + path, {cache:"no-store", signal:AbortSignal.timeout(12000),
    ...(body ? {method, headers:{"Content-Type":"application/json","X-Media-Control":"1"},body:JSON.stringify(body)} : {})});
  const value = await response.json();
  if (!response.ok) throw Error(typeof value.detail === "string" ? value.detail : "Please check the name and try again.");
  return value;
}
function tile(profile, add = false) {
  const button = document.createElement("button"); button.className = "profile-tile";
  button.setAttribute("aria-label", add ? "Add profile" : (manage ? "Edit " : "Watch as ") + profile.name);
  const face = document.createElement("span"); face.className = "profile-face";
  if (!add) { const img = document.createElement("img"); img.src = art(profile.avatar); img.alt = ""; face.append(img); }
  const letter = document.createElement("span"); letter.className = "profile-initial";
  letter.textContent = add ? "+" : [...profile.name][0].toLocaleUpperCase(); face.append(letter);
  const name = document.createElement("span"); name.className = "profile-name"; name.textContent = add ? "Add profile" : profile.name;
  button.append(face,name);
  if (!add && profile.id === (active?.id || remembered())) button.dataset.remembered = "true";
  button.onclick = () => add ? edit(null) : manage ? edit(profile) : choose(profile);
  return button;
}
function draw() {
  $("profile-editor").hidden = true; $("profile-choices").hidden = false;
  $("profile-heading").textContent = manage ? "Make it yours." : "Who’s watching?";
  $("profile-subtitle").textContent = manage ? "A name. A look. A space of your own." : "Your stories. Your place in them.";
  $("profile-list").replaceChildren(...profiles.map(p => tile(p)));
  if (profiles.length < 6) $("profile-list").append(tile(null,true));
  $("profile-manage").textContent = manage ? "Done" : "Manage profiles";
  $("profile-error").textContent = "";
  requestAnimationFrame(() => ($("profile-list").querySelector('[data-remembered]') || $("profile-list").querySelector("button"))?.focus());
}
function edit(profile) {
  editing = profile; chosenAvatar = profile?.avatar || avatarNames[profiles.length % 6];
  $("profile-heading").textContent = profile ? "Your profile." : "A space for you.";
  $("profile-subtitle").textContent = "Pick a name and a look that feels like you.";
  $("profile-choices").hidden = true; $("profile-editor").hidden = false;
  $("profile-name").value = profile?.name || "";
  $("profile-error").textContent = "";
  drawAvatars(); $("profile-name").focus();
}
function drawAvatars() {
  $("profile-avatar-options").replaceChildren(...avatarNames.map(avatar => {
    const b = document.createElement("button"); b.type = "button"; b.className = "avatar-option";
    b.setAttribute("aria-label", avatar + " avatar"); b.setAttribute("aria-pressed", String(avatar === chosenAvatar));
    const img = document.createElement("img"); img.src = art(avatar); img.alt = ""; b.append(img);
    b.onclick = () => {chosenAvatar = avatar; drawAvatars(); $("profile-avatar-options").querySelector(`[aria-label="${avatar} avatar"]`).focus();};
    return b;
  }));
}
async function choose(profile) {
  active = profile; remember(profile.id);
  $("profile-current-name").textContent = profile.name;
  $("profile-current-art").src = art(profile.avatar);
  $("profile-switch").setAttribute("aria-label", `Switch profile, watching as ${profile.name}`);
  $("profiles").close(); manage = false;
  await select(profile);
}
export async function showProfilePicker() {
  manage = false;
  if (!$("profiles").open) $("profiles").showModal();
  $("profile-error").textContent = ""; $("profile-retry").hidden = true;
  try { profiles = await request(); draw(); }
  catch { $("profile-error").textContent = "Unable to load profiles. Check your server and try again."; $("profile-retry").hidden = false; }
}
export function initProfiles(onSelect) {
  select = onSelect;
  $("profile-switch").onclick = showProfilePicker;
  $("profile-manage").onclick = () => {manage = !manage; draw();};
  $("profile-editor-cancel").onclick = draw;
  $("profile-retry").onclick = showProfilePicker;
  $("profiles").addEventListener("cancel", e => { if (!active) e.preventDefault(); });
  $("profile-editor").onsubmit = async e => {
    e.preventDefault(); const button = $("profile-save"); button.disabled = true;
    try {
      const saved = await request(editing ? `/${editing.id}` : "", {name:$("profile-name").value,avatar:chosenAvatar}, editing ? "PUT" : "POST");
      profiles = await request();
      if (active?.id === saved.id) {active = saved; $("profile-current-name").textContent = saved.name; $("profile-current-art").src = art(saved.avatar);}
      if (!editing && !manage) await choose(saved); else draw();
    } catch (error) { $("profile-error").textContent = error.message; }
    finally { button.disabled = false; }
  };
  return showProfilePicker();
}
