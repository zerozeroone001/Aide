import axios from "axios";
import { tokenStore } from "../app/store";

export const http = axios.create({
  baseURL: import.meta.env.VITE_API_BASE_URL || "http://localhost:8000",
  timeout: 10000
});

http.interceptors.request.use((config) => {
  const token = tokenStore.token;
  if (token) config.headers.Authorization = `Bearer ${token}`;
  return config;
});
