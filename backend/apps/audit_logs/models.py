from django.db import models
from django.conf import settings

class AuditLog(models.Model):
    """
    Persisted log for every mobile client action, fulfilling:
    Chapter V.6 Securing:
    'Any action on the mobile application must generate logs on the back-end:
     - Platform (Android, iOS, etc.),
     - Device (iPhone 6G, iPad Air, Samsung Edge, etc.),
     - Application Version.'
    """
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='audit_logs'
    )
    platform = models.CharField(max_length=50, help_text="e.g. iOS, Android")
    device_model = models.CharField(max_length=100, help_text="e.g. iPhone 15 Pro, Pixel 8")
    app_version = models.CharField(max_length=50, help_text="e.g. 1.0.0")
    method = models.CharField(max_length=10)
    endpoint = models.CharField(max_length=255)
    status_code = models.IntegerField()
    ip_address = models.CharField(max_length=45, default='127.0.0.1')
    duration_ms = models.IntegerField(default=0)
    # An action of the app that makes no call of its own (play, pause, the next song...: see
    # `actions.py`), written by `POST /api/logs/`. Empty for the other calls: their method and their
    # address say what they did.
    action = models.CharField(max_length=40, blank=True, default='', help_text="e.g. player.pause")
    detail = models.CharField(max_length=200, blank=True, default='', help_text="e.g. the song that was played")
    timestamp = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        ordering = ['-timestamp']
        verbose_name = 'Audit Log'
        verbose_name_plural = 'Audit Logs'

    def __str__(self):
        what = f" {self.action}" if self.action else ''
        return f"[{self.platform} | {self.device_model} | v{self.app_version}] {self.method} {self.endpoint}{what} ({self.status_code})"
