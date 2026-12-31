package issuer

import (
	"log/slog"
	"net/http"
	"strconv"
	"time"

	"github.com/gin-gonic/gin"
)

const xRequestID = "X-Request-ID"

func recoverFromPanic(ctx *gin.Context, err any) {
	slog.Default().Error("panic", "error", err)
	ctx.AbortWithStatus(http.StatusInternalServerError)
}

func requestLogger(ctx *gin.Context, _ *slog.Logger) *slog.Logger {
	return slog.Default().With(
		slog.String("request_id", ctx.GetHeader(xRequestID)),
	)
}

func requestTimeout(ctx *gin.Context) {
	ctx.JSON(
		http.StatusRequestTimeout,
		gin.H{"error": "timeout"},
	)
}

func httpMetricsMiddleware() gin.HandlerFunc {
	return func(ctx *gin.Context) {
		start := time.Now()

		ctx.Next()

		duration := time.Since(start).Seconds()
		status := strconv.Itoa(ctx.Writer.Status())

		httpRequestsTotal.WithLabelValues(ctx.Request.Method, ctx.FullPath(), status).Inc()
		httpRequestDuration.WithLabelValues(ctx.Request.Method, ctx.FullPath()).Observe(duration)
	}
}
