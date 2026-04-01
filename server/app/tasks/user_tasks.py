from app.tasks.celery_app import celery_app


@celery_app.task
def ping_task() -> str:
    return "pong"
