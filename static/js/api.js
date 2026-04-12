export const api = {
  async req(path, opts = {}) {
    const res = await fetch(path, {
      headers: { "Content-Type": "application/json" },
      ...opts,
    });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    return res.json();
  },
  getState(mode, ym) {
    return this.req(`/api/state?mode=${encodeURIComponent(mode)}&ym=${encodeURIComponent(ym)}`);
  },
  evalMath(expr) {
    return this.req("/api/math/eval", { method: "POST", body: JSON.stringify({ expr }) });
  },
  createTx(payload) {
    return this.req("/api/transactions", { method: "POST", body: JSON.stringify(payload) });
  },
  deleteTx(id) {
    return this.req(`/api/transactions/${id}`, { method: "DELETE" });
  },
  approveTx(id) {
    return this.req(`/api/transactions/${id}/approve`, { method: "POST" });
  },
  rejectTx(id) {
    return this.req(`/api/transactions/${id}/reject`, { method: "POST" });
  },
  createWallet(payload) {
    return this.req("/api/wallets", { method: "POST", body: JSON.stringify(payload) });
  },
  updateWallet(id, payload) {
    return this.req(`/api/wallets/${id}`, { method: "PUT", body: JSON.stringify(payload) });
  },
  deleteWallet(id) {
    return this.req(`/api/wallets/${id}`, { method: "DELETE" });
  },
  createCategory(payload) {
    return this.req("/api/categories", { method: "POST", body: JSON.stringify(payload) });
  },
  upsertBudget(payload) {
    return this.req("/api/budgets", { method: "POST", body: JSON.stringify(payload) });
  },
  copyPrevBudgets(payload) {
    return this.req("/api/budgets/copy-prev", { method: "POST", body: JSON.stringify(payload) });
  },
  createGoal(payload) {
    return this.req("/api/goals", { method: "POST", body: JSON.stringify(payload) });
  },
  contributeGoal(id, amount) {
    return this.req(`/api/goals/${id}/contribute`, { method: "POST", body: JSON.stringify({ amount }) });
  },
  toggleGoalLock(id) {
    return this.req(`/api/goals/${id}/toggle-lock`, { method: "POST" });
  },
  createDebt(payload) {
    return this.req("/api/debts", { method: "POST", body: JSON.stringify(payload) });
  },
  payDebt(id, payload) {
    return this.req(`/api/debts/${id}/pay`, { method: "POST", body: JSON.stringify(payload) });
  },
  archiveDebt(id) {
    return this.req(`/api/debts/${id}/archive`, { method: "POST" });
  },
  createSplit(payload) {
    return this.req("/api/splits", { method: "POST", body: JSON.stringify(payload) });
  },
  toggleSplitMember(id, index) {
    return this.req(`/api/splits/${id}/toggle-member`, { method: "POST", body: JSON.stringify({ index }) });
  },
  createRecurring(payload) {
    return this.req("/api/recurrings", { method: "POST", body: JSON.stringify(payload) });
  },
  toggleRecurring(id) {
    return this.req(`/api/recurrings/${id}/toggle`, { method: "POST" });
  },
  createInstallment(payload) {
    return this.req("/api/installments", { method: "POST", body: JSON.stringify(payload) });
  },
  payInstallment(id) {
    return this.req(`/api/installments/${id}/pay`, { method: "POST" });
  },
  createAsset(payload) {
    return this.req("/api/assets", { method: "POST", body: JSON.stringify(payload) });
  },
  createInvestment(payload) {
    return this.req("/api/investments", { method: "POST", body: JSON.stringify(payload) });
  },
  toggleNoSpend(date) {
    return this.req("/api/streak/no-spend", { method: "POST", body: JSON.stringify({ date }) });
  },
  useShield() {
    return this.req("/api/streak/use-shield", { method: "POST" });
  },
  savvyChat(message) {
    return this.req("/api/savvy/chat", { method: "POST", body: JSON.stringify({ message }) });
  },
  savvyOcr(raw_text) {
    return this.req("/api/savvy/ocr", { method: "POST", body: JSON.stringify({ raw_text }) });
  },
  addMemory(content) {
    return this.req("/api/savvy/memory", { method: "POST", body: JSON.stringify({ content }) });
  },
  deleteMemory(id) {
    return this.req(`/api/savvy/memory/${id}`, { method: "DELETE" });
  },
  saveNote(ym, content) {
    return this.req("/api/notes", { method: "POST", body: JSON.stringify({ ym, content }) });
  },
  readNotifications() {
    return this.req("/api/notifications/read-all", { method: "POST" });
  },
  updateSettings(settings) {
    return this.req("/api/settings", { method: "PUT", body: JSON.stringify(settings) });
  },
  resetAll() {
    return this.req("/api/reset", { method: "POST" });
  },
};
