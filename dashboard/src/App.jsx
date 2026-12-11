
import { useEffect, useMemo, useState } from "react";
import "./App.css";
import ChatWidget from "./ChatWidget";

const API = "https://ai-cyber-threat-intelligence-cy1s.onrender.com";
const PAGE_SIZE = 10;

const purple = "#a78bfa";

function App() {
  const [currentPage, setCurrentPage] = useState("Dashboard");

  const [stats, setStats] = useState({
    total_alerts: 0,
    priority_distribution: [],
    attack_distribution: [],
  });

  const [recentAlerts, setRecentAlerts] = useState([]);
  const [allAlerts, setAllAlerts] = useState([]);
  const [attackAnalytics, setAttackAnalytics] = useState([]);

  const [statsError, setStatsError] = useState("");
  const [alertsError, setAlertsError] = useState("");
  const [analyticsError, setAnalyticsError] = useState("");

  const [loadingAlerts, setLoadingAlerts] = useState(false);
  const [alertsLoaded, setAlertsLoaded] = useState(false);
  const [loadingAnalytics, setLoadingAnalytics] = useState(false);
  const [analyticsLoaded, setAnalyticsLoaded] = useState(false);

  const [priorityFilter, setPriorityFilter] = useState("All");
  const [searchTerm, setSearchTerm] = useState("");
  const [selectedAlert, setSelectedAlert] = useState(null);
  const [currentAlertPage, setCurrentAlertPage] = useState(1);

  // CSV-based AI prediction state
  const [predictionFile, setPredictionFile] = useState(null);
  const [predictionLoading, setPredictionLoading] = useState(false);
  const [predictionError, setPredictionError] = useState("");
  const [predictionResult, setPredictionResult] = useState(null);

  // Load dashboard statistics
  useEffect(() => {
    let cancelled = false;

    fetch(`${API}/api/stats`)
      .then((response) => {
        if (!response.ok) {
          throw new Error(`Statistics request failed: ${response.status}`);
        }
        return response.json();
      })
      .then((data) => {
        if (cancelled) return;

        setStats({
          total_alerts: Number(data.total_alerts) || 0,
          priority_distribution: Array.isArray(data.priority_distribution)
            ? data.priority_distribution
            : [],
          attack_distribution: Array.isArray(data.attack_distribution)
            ? data.attack_distribution
            : [],
        });

        setStatsError("");
      })
      .catch((error) => {
        console.error("Failed to load statistics:", error);
        if (!cancelled) {
          setStatsError(
            "Could not load statistics. Check that FastAPI is running."
          );
        }
      });

    return () => {
      cancelled = true;
    };
  }, []);

  // Load recent critical alerts
  useEffect(() => {
    let cancelled = false;

    fetch(`${API}/api/critical-alerts`)
      .then((response) => {
        if (!response.ok) {
          throw new Error(`Critical alerts request failed: ${response.status}`);
        }
        return response.json();
      })
      .then((data) => {
        const rows = Array.isArray(data)
          ? data
          : Array.isArray(data.alerts)
            ? data.alerts
            : Array.isArray(data.results)
              ? data.results
              : [];

        if (!cancelled) {
          setRecentAlerts(rows.slice(0, 5));
        }
      })
      .catch((error) => {
        console.error("Failed to load critical alerts:", error);
      });

    return () => {
      cancelled = true;
    };
  }, []);

  // Load alerts when the Alerts page is opened
  useEffect(() => {
    if (currentPage !== "Alerts" || alertsLoaded) return;

    let cancelled = false;

    async function loadAlerts() {
      setLoadingAlerts(true);
      setAlertsError("");

      try {
        const [response, mediumResponse] = await Promise.all([
          fetch(`${API}/api/alerts?limit=500`),
          fetch(`${API}/api/alerts?priority=Medium&limit=500`)
        ]);
        
        if (!response.ok || !mediumResponse.ok) {
          throw new Error("Alerts request failed");
        }
        
        const data = await response.json();
        
        const mediumData = await mediumResponse.json();
        const rows = Array.isArray(data.alerts) ? data.alerts : [];
        const mediumRows = Array.isArray(mediumData.alerts) ? mediumData.alerts : [];
        
        const uniqueRows = Array.from(
          new Map(
            [...rows, ...mediumRows].map(alert => [alert.alert_id, alert])
          ).values()
        );

        if (!cancelled) {
          setAllAlerts(uniqueRows);;
          setAlertsLoaded(true);

          if (rows.length === 0) {
            setAlertsError("The API returned no alert records.");
          }
        }
      } catch (error) {
        console.error("Failed to load alerts:", error);

        if (!cancelled) {
          setAlertsError(
            "Could not load alerts. Check the FastAPI server and /api/alerts endpoint."
          );
        }
      } finally {
        if (!cancelled) setLoadingAlerts(false);
      }
    }

    loadAlerts();

    return () => {
      cancelled = true;
    };
  }, [currentPage, alertsLoaded]);

  // Load attack analytics from the real API
  useEffect(() => {
    if (currentPage !== "Threat Analytics" || analyticsLoaded) return;

    let cancelled = false;

    async function loadAnalytics() {
      setLoadingAnalytics(true);
      setAnalyticsError("");

      try {
        const response = await fetch(`${API}/api/attacks`);

        if (!response.ok) {
          throw new Error(`Attack analytics request failed: ${response.status}`);
        }

        const data = await response.json();

        const rows = Array.isArray(data)
          ? data
          : Array.isArray(data.attacks)
            ? data.attacks
            : Array.isArray(data.results)
              ? data.results
              : [];

        if (!cancelled) {
          setAttackAnalytics(rows);
          setAnalyticsLoaded(true);

          if (rows.length === 0) {
            setAnalyticsError(
              "No attack analytics were returned by the API."
            );
          }
        }
      } catch (error) {
        console.error("Failed to load attack analytics:", error);

        if (!cancelled) {
          setAnalyticsError(
            "Could not load attack analytics. Check that /api/attacks works."
          );
        }
      } finally {
        if (!cancelled) setLoadingAnalytics(false);
      }
    }

    loadAnalytics();

    return () => {
      cancelled = true;
    };
  }, [currentPage, analyticsLoaded]);

  const getCount = (name) =>
    Number(
      stats.priority_distribution.find(
        (item) =>
          String(item.priority || "").toLowerCase() === name.toLowerCase()
      )?.count || 0
    );

  const attackTypes = stats.attack_distribution;

  const maxAttackCount = Math.max(
    1,
    ...attackTypes.map((item) => Number(item.count) || 0)
  );

  const formatNumber = (value) => {
    const number = Number(value);
    return Number.isFinite(number) ? number.toLocaleString() : "N/A";
  };

  const formatScore = (value) => {
    if (value === null || value === undefined || value === "") return "N/A";

    const number = Number(value);
    return Number.isFinite(number) ? number.toFixed(2) : "N/A";
  };

  const formatPercent = (value) => {
    if (value === null || value === undefined || value === "") return "N/A";

    const number = Number(value);
    return Number.isFinite(number) ? `${number.toFixed(2)}%` : "N/A";
  };

  const getPriorityClass = (priority) => {
    const value = String(priority || "").toLowerCase();

    if (value === "critical") return "critical-text";
    if (value === "high") return "high-text";
    if (value === "medium") return "medium-text";
    if (value === "low") return "low-text";

    return "";
  };

  const getConfidence = (alert) =>
    alert.confidence_percent ?? alert.confidence;

  const getReliability = (alert) =>
    alert.reliability_percent ?? alert.reliability;

  // Search and filter the loaded alert records
  const filteredAlerts = useMemo(() => {
    const query = searchTerm.trim().toLowerCase();

    return allAlerts.filter((alert) => {
      const matchesPriority =
        priorityFilter === "All" ||
        String(alert.priority || "").toLowerCase() ===
          priorityFilter.toLowerCase();

      const matchesSearch =
        !query ||
        String(alert.attack_type || "").toLowerCase().includes(query) ||
        String(alert.alert_id || "").toLowerCase().includes(query) ||
        String(alert.status || "").toLowerCase().includes(query);

      return matchesPriority && matchesSearch;
    });
  }, [allAlerts, priorityFilter, searchTerm]);

  const totalAlertPages = Math.max(
    1,
    Math.ceil(filteredAlerts.length / PAGE_SIZE)
  );

  const paginatedAlerts = filteredAlerts.slice(
    (currentAlertPage - 1) * PAGE_SIZE,
    currentAlertPage * PAGE_SIZE
  );

  // Use API analytics data when available; use stats counts as fallback.
  const normalizedAnalytics = useMemo(() => {
    if (attackAnalytics.length > 0) {
      return attackAnalytics
        .map((item) => ({
          attack_type: item.attack_type || "Unknown",
          count: Number(item.count) || 0,
          threat_score: Number(
            item.average_threat_score ?? item.avg_threat_score
          ),
          confidence: Number(
            item.average_confidence ?? item.avg_confidence
          ),
          reliability: Number(
            item.average_reliability ?? item.avg_reliability
          ),
        }))
        .sort((a, b) => b.count - a.count);
    }

    return attackTypes
      .map((item) => ({
        attack_type: item.attack_type || "Unknown",
        count: Number(item.count) || 0,
        threat_score: NaN,
        confidence: NaN,
        reliability: NaN,
      }))
      .sort((a, b) => b.count - a.count);
  }, [attackAnalytics, attackTypes]);

  const totalAttackRecords = normalizedAnalytics.reduce(
    (total, item) => total + item.count,
    0
  );

  const averageAttackCount =
    normalizedAnalytics.length > 0
      ? totalAttackRecords / normalizedAnalytics.length
      : 0;

  function openPage(page) {
    setCurrentPage(page);
    setSelectedAlert(null);

    if (page === "Alerts") {
      setCurrentAlertPage(1);
    }
  }

  async function runPrediction() {
    if (!predictionFile) {
      setPredictionError("Please choose a CSV file before starting analysis.");
      return;
    }

    setPredictionLoading(true);
    setPredictionError("");
    setPredictionResult(null);

    try {
      const formData = new FormData();
      formData.append("file", predictionFile);

      const response = await fetch(`${API}/api/predict`, {
        method: "POST",
        body: formData,
      });

      const data = await response.json().catch(() => ({}));

      if (!response.ok) {
        const detail = data.detail || data.message || `Prediction request failed (${response.status}).`;
        throw new Error(typeof detail === "string" ? detail : JSON.stringify(detail));
      }

      setPredictionResult(data);
    } catch (error) {
      console.error("Prediction failed:", error);
      setPredictionError(
        error.message || "Could not analyze this CSV. Check that FastAPI is running."
      );
    } finally {
      setPredictionLoading(false);
    }
  }

  function renderAlertRow(alert, index) {
    return (
      <div
        className="table-row alert-row"
        key={alert.alert_id ?? `${alert.attack_type}-${index}`}
        onClick={() => {
          setSelectedAlert(alert);
          setCurrentPage("Alerts");
        }}
        onKeyDown={(event) => {
          if (event.key === "Enter" || event.key === " ") {
            setSelectedAlert(alert);
            setCurrentPage("Alerts");
          }
        }}
        role="button"
        tabIndex={0}
        title="Click to inspect alert details"
        style={{ cursor: "pointer" }}
      >
        <span>{alert.attack_type || "Unknown"}</span>
        <strong>{formatScore(alert.threat_score)}</strong>
        <span>{formatPercent(getConfidence(alert))}</span>
        <span>{formatPercent(getReliability(alert))}</span>
        <b className={`priority ${getPriorityClass(alert.priority)}`}>
          {alert.priority || "Unknown"}
        </b>
      </div>
    );
  }

  function renderAlertTable(rows) {
    return (
      <div className="alert-table">
        <div className="table-row table-heading">
          <span>Attack Type</span>
          <span>Threat Score</span>
          <span>Confidence</span>
          <span>Reliability</span>
          <span>Priority</span>
        </div>

        {rows.map((alert, index) => renderAlertRow(alert, index))}

        {rows.length === 0 && (
          <p className="empty-state">No matching alerts found.</p>
        )}
      </div>
    );
  }

  return (
    <div className="app">
      {/* Sidebar */}
      <aside className="sidebar">
        <div className="brand">
          <div className="brand-icon">🛡</div>
          <div>
            <h2>CyberIntel</h2>
            <span>Threat Intelligence</span>
          </div>
        </div>

        <nav>
          {[
            ["Dashboard", "▣"],
            ["Alerts", "⚠"],
            ["Threat Analytics", "◈"],
            ["AI Prediction", "✦"],
            ["Attack Intelligence", "◉"],
            ["System", "⚙"],
          ].map(([page, icon]) => (
            <button
              key={page}
              type="button"
              className={`nav-item ${currentPage === page ? "active" : ""}`}
              onClick={() => openPage(page)}
            >
              {icon} {page}
            </button>
          ))}
        </nav>

        <div className="system-status">
          <span className="status-dot" />
          <div>
            <strong>System Online</strong>
            <small>FastAPI backend</small>
          </div>
        </div>
      </aside>

      {/* Main content */}
      <main className="main-content">
        <header className="topbar">
          <div>
            <h1>
              {selectedAlert && currentPage === "Alerts"
                ? "Alert Details"
                : currentPage === "Dashboard"
                  ? "Security Overview"
                  : currentPage}
            </h1>
            <p>AI-powered cyber threat intelligence platform</p>
          </div>

          <div className="topbar-right">
            <span className="live-badge">
              <span className="status-dot" />
              LIVE
            </span>
            <div className="profile">SA</div>
          </div>
        </header>

        {/* Dashboard */}
        {currentPage === "Dashboard" && (
          <>
            {statsError && (
              <p className="error-message">{statsError}</p>
            )}

            <section className="stats-grid">
              <div className="stat-card">
                <span className="stat-label">Total Alerts</span>
                <strong>{formatNumber(stats.total_alerts)}</strong>
                <small>Records in the alert database</small>
              </div>

              <div className="stat-card critical">
                <span className="stat-label">Critical Alerts</span>
                <strong>{formatNumber(getCount("Critical"))}</strong>
                <small>Require immediate attention</small>
              </div>

              <div className="stat-card high">
                <span className="stat-label">High Priority</span>
                <strong>{formatNumber(getCount("High"))}</strong>
                <small>Require investigation</small>
              </div>

              <div className="stat-card">
                <span className="stat-label">Attack Types</span>
                <strong>{attackTypes.length}</strong>
                <small>Classes in the alert database</small>
              </div>
            </section>

            <section className="content-grid">
              <div className="panel">
                <div className="panel-header">
                  <div>
                    <h2>Threat Activity</h2>
                    <p>Alert count by attack category</p>
                  </div>
                  <span className="panel-badge">CICIDS2017</span>
                </div>

                <div className="chart-placeholder">
                  {attackTypes
                    .slice()
                    .sort((a, b) => Number(b.count) - Number(a.count))
                    .slice(0, 6)
                    .map((attack) => {
                      const count = Number(attack.count) || 0;
                      const height = Math.max(
                        4,
                        (count / maxAttackCount) * 90
                      );

                      return (
                        <div
                          className="bar"
                          key={attack.attack_type}
                          style={{ height: `${height}%` }}
                          title={`${attack.attack_type}: ${formatNumber(count)}`}
                        >
                          <span>
                            {attack.attack_type
                              .replace("DoS ", "")
                              .replace("Web Attack - ", "Web ")}
                          </span>
                        </div>
                      );
                    })}
                </div>
              </div>

              <div className="panel">
                <div className="panel-header">
                  <div>
                    <h2>Model Performance</h2>
                    <p>Selected prediction model</p>
                  </div>
                  <span className="model-badge">XGBoost</span>
                </div>

                <div className="model-metrics">
                  <div>
                    <span>Accuracy</span>
                    <strong>99.88%</strong>
                  </div>
                  <div>
                    <span>Macro F1</span>
                    <strong>85.40%</strong>
                  </div>
                  <div>
                    <span>Average Confidence</span>
                    <strong>99.89%</strong>
                  </div>
                </div>

                <p className="note">
                  Model metrics are from the current CICIDS2017 evaluation.
                </p>
              </div>
            </section>

            <section className="panel alerts-panel">
              <div className="panel-header">
                <div>
                  <h2>Recent Critical Alerts</h2>
                  <p>Latest records returned by the critical-alerts API</p>
                </div>

                <button
                  type="button"
                  className="view-btn"
                  onClick={() => openPage("Alerts")}
                >
                  View All Alerts →
                </button>
              </div>

              {recentAlerts.length > 0
                ? renderAlertTable(recentAlerts)
                : (
                  <p className="empty-state">
                    No critical alerts available, or the API is unavailable.
                  </p>
                )}
            </section>
          </>
        )}

        {/* Alerts */}
        {currentPage === "Alerts" && (
          <>
            {selectedAlert ? (
              <section className="panel">
                <div className="panel-header">
                  <div>
                    <h2>Alert Information</h2>
                    <p>Details from the selected database record</p>
                  </div>

                  <button
                    type="button"
                    className="view-btn"
                    onClick={() => setSelectedAlert(null)}
                  >
                    ← Back to Alerts
                  </button>
                </div>

                <div className="model-metrics">
                  {Object.entries(selectedAlert).map(([key, value]) => (
                    <div key={key}>
                      <span>{key.replaceAll("_", " ")}</span>
                      <strong style={{ overflowWrap: "anywhere" }}>
                        {value == null ? "N/A" : String(value)}
                      </strong>
                    </div>
                  ))}
                </div>
              </section>
            ) : (
              <section className="panel alerts-panel">
                <div className="panel-header">
                  <div>
                    <h2>Security Alerts</h2>
                    <p>Search, filter, and inspect alerts loaded from SQLite.</p>
                  </div>

                  <span className="panel-badge">
                    {formatNumber(filteredAlerts.length)} results
                  </span>
                </div>

                <div className="alert-controls">
                  <input
                    type="search"
                    placeholder="Search attack type, alert ID, or status..."
                    value={searchTerm}
                    onChange={(event) => {
                      setSearchTerm(event.target.value);
                      setCurrentAlertPage(1);
                    }}
                    aria-label="Search alerts"
                  />

                  <select
                    value={priorityFilter}
                    onChange={(event) => {
                      setPriorityFilter(event.target.value);
                      setCurrentAlertPage(1);
                    }}
                    aria-label="Filter alerts by priority"
                  >
                    <option value="All">All priorities</option>
                    <option value="Critical">Critical</option>
                    <option value="High">High</option>
                    <option value="Medium">Medium</option>
                    <option value="Low">Low</option>
                  </select>
                </div>

                {loadingAlerts && (
                  <p className="message">Loading alerts from the API...</p>
                )}

                {alertsError && (
                  <>
                    <p className="error-message">{alertsError}</p>
                    <button
                      type="button"
                      className="view-btn"
                      onClick={() => {
                        setAlertsLoaded(false);
                        setAlertsError("");
                      }}
                    >
                      Retry loading alerts
                    </button>
                  </>
                )}

                {!loadingAlerts && !alertsError && (
                  <>
                    {renderAlertTable(paginatedAlerts)}

                    <div className="pagination">
                      <span>
                        Showing{" "}
                        {filteredAlerts.length === 0
                          ? 0
                          : (currentAlertPage - 1) * PAGE_SIZE + 1}
                        {"–"}
                        {Math.min(
                          currentAlertPage * PAGE_SIZE,
                          filteredAlerts.length
                        )}{" "}
                        of {filteredAlerts.length}
                      </span>

                      <div className="pagination-actions">
                        <button
                          type="button"
                          className="view-btn"
                          disabled={currentAlertPage <= 1}
                          onClick={() =>
                            setCurrentAlertPage((page) =>
                              Math.max(1, page - 1)
                            )
                          }
                        >
                          Previous
                        </button>

                        <span>
                          Page {currentAlertPage} of {totalAlertPages}
                        </span>

                        <button
                          type="button"
                          className="view-btn"
                          disabled={currentAlertPage >= totalAlertPages}
                          onClick={() =>
                            setCurrentAlertPage((page) =>
                              Math.min(totalAlertPages, page + 1)
                            )
                          }
                        >
                          Next
                        </button>
                      </div>
                    </div>
                  </>
                )}

                <p className="note">
                  Search and filters cover the first 500 records loaded from
                  the API, not the entire database.
                </p>
              </section>
            )}
          </>
        )}

        {/* NEW: Threat Analytics */}
        {currentPage === "Threat Analytics" && (
          <>
            <section className="stats-grid">
              <div className="stat-card">
                <span className="stat-label">Attack Categories</span>
                <strong>{normalizedAnalytics.length}</strong>
                <small>Categories returned by the API</small>
              </div>

              <div className="stat-card">
                <span className="stat-label">Alert Records</span>
                <strong>{formatNumber(totalAttackRecords)}</strong>
                <small>Sum of category record counts</small>
              </div>

              <div className="stat-card high">
                <span className="stat-label">Largest Category</span>
                <strong>
                  {normalizedAnalytics[0]
                    ? formatNumber(normalizedAnalytics[0].count)
                    : "—"}
                </strong>
                <small>
                  {normalizedAnalytics[0]?.attack_type || "No data available"}
                </small>
              </div>

              <div className="stat-card">
                <span className="stat-label">Average Category Size</span>
                <strong>{formatNumber(Math.round(averageAttackCount))}</strong>
                <small>Records per category, on average</small>
              </div>
            </section>

            <section className="panel" style={{ marginBottom: 18 }}>
              <div className="panel-header">
                <div>
                  <h2>Attack Distribution</h2>
                  <p>
                    Compare the number of alert records across attack types.
                  </p>
                </div>
                <span className="panel-badge">Live API data</span>
              </div>

              {loadingAnalytics && (
                <p className="message">Loading attack analytics...</p>
              )}

              {analyticsError && (
                <div>
                  <p className="error-message">{analyticsError}</p>
                  <button
                    type="button"
                    className="view-btn"
                    onClick={() => {
                      setAnalyticsLoaded(false);
                      setAnalyticsError("");
                    }}
                  >
                    Retry analytics
                  </button>
                </div>
              )}

              {!loadingAnalytics &&
                !analyticsError &&
                normalizedAnalytics.length > 0 && (
                  <div className="analytics-bars">
                    {normalizedAnalytics.map((item) => {
                      const maximum = Math.max(
                        1,
                        ...normalizedAnalytics.map((row) => row.count)
                      );

                      const width = (item.count / maximum) * 100;

                      return (
                        <div className="analytics-bar-row" key={item.attack_type}>
                          <div className="analytics-bar-label">
                            <span>{item.attack_type}</span>
                            <strong>{formatNumber(item.count)}</strong>
                          </div>

                          <div className="analytics-track">
                            <div
                              className="analytics-fill"
                              style={{ width: `${width}%` }}
                            />
                          </div>
                        </div>
                      );
                    })}
                  </div>
                )}
            </section>

            <section className="panel">
              <div className="panel-header">
                <div>
                  <h2>Attack Intelligence Summary</h2>
                  <p>
                    Threat score, confidence and reliability where supplied
                    by the API.
                  </p>
                </div>
                <span className="panel-badge">
                  {normalizedAnalytics.length} categories
                </span>
              </div>

              {!loadingAnalytics && normalizedAnalytics.length > 0 && (
                <div className="analytics-table-wrap">
                  <table className="analytics-table">
                    <thead>
                      <tr>
                        <th>Attack Type</th>
                        <th>Records</th>
                        <th>Average Threat Score</th>
                        <th>Average Confidence</th>
                        <th>Average Reliability</th>
                      </tr>
                    </thead>

                    <tbody>
                      {normalizedAnalytics.map((item) => (
                        <tr key={item.attack_type}>
                          <td>{item.attack_type}</td>
                          <td>{formatNumber(item.count)}</td>
                          <td>{formatScore(item.threat_score)}</td>
                          <td>{formatPercent(item.confidence)}</td>
                          <td>{formatPercent(item.reliability)}</td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}

              <p className="note">
                These are aggregated records from the existing dataset and
                alert database. They are not live network traffic.
              </p>
            </section>
          </>
        )}

        {/* AI Prediction */}
        {currentPage === "AI Prediction" && (
          <>
            <section className="panel prediction-upload-panel">
              <div className="panel-header">
                <div>
                  <h2>Network Traffic Analysis</h2>
                  <p>Upload a CSV containing the 71 features expected by the trained XGBoost model.</p>
                </div>
                <span className="model-badge">XGBoost</span>
              </div>

              <label className="prediction-dropzone" htmlFor="prediction-csv">
                <span className="prediction-upload-icon">⇧</span>
                <strong>{predictionFile ? predictionFile.name : "Choose a network traffic CSV"}</strong>
                <small>{predictionFile ? `${(predictionFile.size / 1024).toFixed(1)} KB selected` : "Select a .csv file from your computer"}</small>
                <input
                  id="prediction-csv"
                  type="file"
                  accept=".csv,text/csv"
                  onChange={(event) => {
                    const file = event.target.files?.[0] || null;
                    setPredictionFile(file);
                    setPredictionError("");
                    setPredictionResult(null);
                  }}
                />
              </label>

              <div className="prediction-actions">
                <button
                  type="button"
                  className="prediction-button"
                  onClick={runPrediction}
                  disabled={!predictionFile || predictionLoading}
                >
                  {predictionLoading ? "Analyzing traffic..." : "✦  Analyze with AI"}
                </button>
                {predictionFile && (
                  <button
                    type="button"
                    className="view-btn"
                    onClick={() => {
                      setPredictionFile(null);
                      setPredictionResult(null);
                      setPredictionError("");
                      const input = document.getElementById("prediction-csv");
                      if (input) input.value = "";
                    }}
                  >
                    Remove file
                  </button>
                )}
              </div>

              {predictionError && <p className="error-message">{predictionError}</p>}
              {predictionLoading && <p className="message">The model is analyzing the uploaded records. Please wait...</p>}
            </section>

            {predictionResult && (() => {
              const result = predictionResult;
              const total = Number(result.total_records ?? result.total ?? 0);
              const benign = Number(result.benign_records ?? result.benign_count ?? 0);
              const malicious = Number(result.malicious_records ?? result.malicious_count ?? Math.max(0, total - benign));
              const distribution = result.attack_distribution && !Array.isArray(result.attack_distribution)
                ? Object.entries(result.attack_distribution)
                : Array.isArray(result.attack_distribution)
                  ? result.attack_distribution.map((item) => [item.attack_type || item.label || "Unknown", item.count ?? item.total ?? 0])
                  : [];
              const predictions = Array.isArray(result.predictions) ? result.predictions : [];

              return (
                <>
                  <section className="stats-grid prediction-stats-grid">
                    <div className="stat-card"><span className="stat-label">Total Records</span><strong>{formatNumber(total)}</strong><small>Rows analyzed from uploaded CSV</small></div>
                    <div className="stat-card prediction-benign"><span className="stat-label">Benign</span><strong>{formatNumber(benign)}</strong><small>Predicted normal traffic</small></div>
                    <div className="stat-card critical"><span className="stat-label">Malicious Predictions</span><strong>{formatNumber(malicious)}</strong><small>Predicted threat records</small></div>
                  </section>

                  <section className="panel prediction-results-panel">
                    <div className="panel-header">
                      <div><h2>Attack Distribution</h2><p>Predicted classes in the uploaded file</p></div>
                      <span className="panel-badge">{distribution.length} classes</span>
                    </div>
                    {distribution.length > 0 ? (
                      <div className="analytics-list">
                        {distribution.map(([name, count]) => (
                          <div className="analytics-item" key={name}><span>{name}</span><strong>{formatNumber(count)}</strong></div>
                        ))}
                      </div>
                    ) : <p className="empty-state">No attack distribution was included in the API response.</p>}
                  </section>

                  <section className="panel prediction-results-panel">
                    <div className="panel-header">
                      <div><h2>Individual Predictions</h2><p>Model output for each uploaded row</p></div>
                      <span className="panel-badge">{formatNumber(predictions.length)} rows</span>
                    </div>
                    {predictions.length > 0 ? (
                      <div className="prediction-table-wrap">
                        <table className="analytics-table prediction-table">
                          <thead><tr><th>Row</th><th>Predicted Class</th><th>Confidence</th><th>Classification</th></tr></thead>
                          <tbody>
                            {predictions.map((item, index) => {
                              const attack = item.attack_type || item.predicted_class || item.prediction || "Unknown";
                              const confidence = item.confidence_percent ?? item.confidence ?? item.confidence_score;
                              const isBenign = String(attack).toLowerCase() === "benign";
                              return <tr key={item.row ?? index}><td>{item.row ?? index + 1}</td><td>{attack}</td><td>{confidence == null ? "N/A" : `${Number(confidence).toFixed(2)}%`}</td><td><span className={`prediction-tag ${isBenign ? "benign-tag" : "malicious-tag"}`}>{isBenign ? "BENIGN" : "MALICIOUS"}</span></td></tr>;
                            })}
                          </tbody>
                        </table>
                      </div>
                    ) : <p className="empty-state">No individual prediction rows were included in the API response.</p>}
                  </section>

                  <p className="note">These are model predictions for the uploaded CSV, not evidence of live network activity. Confidence is the model's prediction confidence, not an accuracy measurement.</p>
                </>
              );
            })()}
          </>
        )}

        {/* Attack Intelligence */}
        {currentPage === "Attack Intelligence" && (
          <section className="panel">
            <div className="panel-header">
              <div>
                <h2>Attack Intelligence</h2>
                <p>Attack categories and record counts from the database.</p>
              </div>
            </div>

            <div className="analytics-list">
              {attackTypes.map((attack) => (
                <div className="analytics-item" key={attack.attack_type}>
                  <span>{attack.attack_type}</span>
                  <strong>{formatNumber(attack.count)} records</strong>
                </div>
              ))}
            </div>
          </section>
        )}

        {/* System */}
        {currentPage === "System" && (
          <section className="panel">
            <h2>System Information</h2>

            <div className="analytics-list">
              <div className="analytics-item">
                <span>Backend API</span>
                <strong>FastAPI</strong>
              </div>

              <div className="analytics-item">
                <span>Database</span>
                <strong>SQLite</strong>
              </div>

              <div className="analytics-item">
                <span>Prediction Model</span>
                <strong>XGBoost</strong>
              </div>

              <div className="analytics-item">
                <span>Dataset</span>
                <strong>CICIDS2017</strong>
              </div>

              <div className="analytics-item">
                <span>Total alert records</span>
                <strong>{formatNumber(stats.total_alerts)}</strong>
              </div>

              <div className="analytics-item">
                <span>API base URL</span>
                <strong>{API}</strong>
              </div>
            </div>
          </section>
        )}
      </main>
      <ChatWidget apiBase={API} />
    </div>
  );
}

export default App;
