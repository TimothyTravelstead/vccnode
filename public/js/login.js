/**
 * VCC Node Login Page
 */

const messageDiv = document.getElementById('LogonMessage');
const loginForm = document.getElementById('loginForm');
const usernameInput = document.getElementById('username');
const passwordInput = document.getElementById('password');
const roleSelect = document.getElementById('role');
const hotlineInput = document.getElementById('hotline');
const traineeRow = document.getElementById('traineeRow');
const traineeSelect = document.getElementById('trainees');
const chatOnlyCheckbox = document.getElementById('chatOnly');
const submitButton = document.getElementById('submitButton');

let verifiedUser = null;
let socket = null;

// Show message
function showMessage(text, type = 'info') {
    messageDiv.textContent = text;
    messageDiv.className = type;
}

// Hotline selection removed - routing handled by system

// Load available trainees (for trainer login)
async function loadTrainees() {
    try {
        const response = await fetch('/api/identity/trainees');
        const data = await response.json();

        traineeSelect.innerHTML = '';
        if (data.trainees.length === 0) {
            const option = document.createElement('option');
            option.disabled = true;
            option.textContent = 'No trainees available';
            traineeSelect.appendChild(option);
        } else {
            data.trainees.forEach(t => {
                const option = document.createElement('option');
                option.value = t.id;
                option.textContent = t.displayName;
                traineeSelect.appendChild(option);
            });
        }
    } catch (err) {
        console.error('Failed to load trainees:', err);
    }
}

// Verify credentials and get available roles
async function verifyCredentials() {
    const username = usernameInput.value.trim();
    const password = passwordInput.value;

    if (!username || !password) {
        return;
    }

    try {
        showMessage('Verifying credentials...');

        const response = await fetch('/api/identity/verify', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ username, password })
        });

        const data = await response.json();

        if (!data.valid) {
            showMessage('Invalid username or password', 'error');
            roleSelect.innerHTML = '<option value="">-- Invalid credentials --</option>';
            roleSelect.disabled = true;
            verifiedUser = null;
            return;
        }

        verifiedUser = data.user;
        showMessage(`Welcome, ${data.user.firstName}!`, 'success');

        // Populate role dropdown
        roleSelect.innerHTML = '';
        data.availableRoles.forEach(r => {
            const option = document.createElement('option');
            option.value = r.code;
            option.textContent = r.name;
            roleSelect.appendChild(option);
        });
        roleSelect.disabled = false;

        // Check if trainer role available
        checkTrainerRole();

    } catch (err) {
        console.error('Verification error:', err);
        showMessage('Connection error. Please try again.', 'error');
    }
}

// Show/hide trainee selection when trainer role selected
function checkTrainerRole() {
    const isTrainer = roleSelect.value === 'trainer';
    traineeRow.style.display = isTrainer ? 'block' : 'none';

    if (isTrainer) {
        loadTrainees();
    }
}

// Handle login
async function handleLogin(e) {
    e.preventDefault();

    const username = usernameInput.value.trim();
    const password = passwordInput.value;
    const role = roleSelect.value;
    const hotlineId = null; // Routing handled by system
    const isChatOnly = chatOnlyCheckbox.checked;

    // Get selected trainees (IDs and names)
    const selectedTrainees = Array.from(traineeSelect.selectedOptions).map(o => ({
        id: parseInt(o.value),
        name: o.textContent
    }));
    const traineeIds = selectedTrainees.map(t => t.id);
    const traineeNames = selectedTrainees.map(t => t.name);

    if (!username || !password) {
        showMessage('Please enter username and password', 'error');
        return;
    }

    if (!role) {
        showMessage('Please verify credentials first (tab out of password field)', 'error');
        return;
    }

    submitButton.disabled = true;
    showMessage('Logging in...');

    try {
        // Step 1: Get JWT token
        const response = await fetch('/api/identity/login', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                username,
                password,
                role,
                hotlineId,
                isChatOnly,
                traineeIds
            })
        });

        const data = await response.json();

        if (!data.success) {
            showMessage(data.error || 'Login failed', 'error');
            submitButton.disabled = false;
            return;
        }

        showMessage('Connecting to server...');

        // Store token and complete user session data
        localStorage.setItem('vcc_token', data.token);
        localStorage.setItem('vcc_user', JSON.stringify({
            // User identity from API
            id: data.user.id,
            username: data.user.username,
            firstName: data.user.firstName,
            lastName: data.user.lastName,
            // Role and permissions from API
            role: data.role,
            capabilities: data.capabilities,
            availableRoles: data.availableRoles,
            // Login options selected by user
            isChatOnly: isChatOnly,
            hotlineId: hotlineId,
            traineeIds: traineeIds,
            traineeNames: traineeNames,
            // Metadata
            expiresIn: data.expiresIn,
            loginAt: new Date().toISOString()
        }));

        // Step 2: Connect WebSocket
        socket = io({
            auth: { token: data.token }
        });

        socket.on('connected', (socketData) => {
            showMessage('Login successful! Redirecting...', 'success');

            // Redirect to dashboard
            setTimeout(() => {
                window.location.href = '/dashboard.html';
            }, 1000);
        });

        socket.on('connect_error', (err) => {
            showMessage('Connection failed: ' + err.message, 'error');
            submitButton.disabled = false;
            localStorage.removeItem('vcc_token');
            localStorage.removeItem('vcc_user');
        });

        socket.on('error', (err) => {
            showMessage('Error: ' + err.message, 'error');
            submitButton.disabled = false;
        });

    } catch (err) {
        console.error('Login error:', err);
        showMessage('Connection error. Please try again.', 'error');
        submitButton.disabled = false;
    }
}

// Event listeners
passwordInput.addEventListener('blur', verifyCredentials);
usernameInput.addEventListener('blur', () => {
    if (passwordInput.value) {
        verifyCredentials();
    }
});

roleSelect.addEventListener('change', checkTrainerRole);
loginForm.addEventListener('submit', handleLogin);

// Initialize
showMessage('Enter your credentials to log in');
