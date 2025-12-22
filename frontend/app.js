// Local backend URL
// In AWS this will be replaced by the Load Balancer DNS
const BASE_API = "http://localhost:3001";

const btnHealth = document.getElementById("btnHealth");
const healthResult = document.getElementById("healthResult");

const form = document.getElementById("userForm");
const saveResult = document.getElementById("saveResult");

const btnLoad = document.getElementById("btnLoad");
const userList = document.getElementById("userList");

btnHealth.addEventListener("click", async () => {
  healthResult.textContent = "Testing backend...";
  healthResult.className = "small";

  try {
    const response = await fetch(`${BASE_API}/health`);
    const data = await response.json();
    healthResult.textContent = `OK: ${JSON.stringify(data)}`;
    healthResult.className = "small ok";
  } catch (error) {
    healthResult.textContent = `Error: ${error.message}`;
    healthResult.className = "small error";
  }
});

form.addEventListener("submit", async (event) => {
  event.preventDefault();
  saveResult.textContent = "Saving...";
  saveResult.className = "small";

  const firstNames = document.getElementById("firstNames").value.trim();
  const lastNames = document.getElementById("lastNames").value.trim();

  try {
    const response = await fetch(`${BASE_API}/api/users`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ firstNames, lastNames })
    });

    const data = await response.json();
    if (!response.ok) throw new Error(data.message || "Save failed");

    saveResult.textContent = `Saved successfully. ID: ${data.id}`;
    saveResult.className = "small ok";
    form.reset();
  } catch (error) {
    saveResult.textContent = `Error: ${error.message}`;
    saveResult.className = "small error";
  }
});

btnLoad.addEventListener("click", loadUsers);

async function loadUsers() {
  userList.innerHTML = "<li>Loading...</li>";

  try {
    const response = await fetch(`${BASE_API}/api/users`);
    const data = await response.json();

    userList.innerHTML = "";
    (data.users || []).forEach(user => {
      const li = document.createElement("li");
      li.textContent = `${user.firstNames} ${user.lastNames}`;
      userList.appendChild(li);
    });

    if ((data.users || []).length === 0) {
      userList.innerHTML = "<li>No users found.</li>";
    }
  } catch (error) {
    userList.innerHTML = `<li class="error">Error: ${error.message}</li>`;
  }
}
