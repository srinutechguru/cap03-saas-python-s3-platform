import os
import boto3
from botocore.exceptions import ClientError
from fastapi import FastAPI, File, HTTPException, Response, UploadFile
from prometheus_client import CONTENT_TYPE_LATEST, Counter, generate_latest

APP_ENV = os.getenv("APP_ENV", "dev")
AWS_REGION = os.getenv("AWS_REGION", "ap-south-1")
S3_BUCKET = os.getenv("S3_BUCKET", "srinutechguru-cap03-dev")
S3_ENDPOINT_URL = os.getenv("S3_ENDPOINT_URL", "").strip() or None

app = FastAPI(
    title="SrinuTechGuru Cap03 SaaS S3 Platform",
    version="1.0.0",
)

UPLOAD_COUNTER = Counter(
    "srinutechguru_cap03_uploads_total",
    "Total documents uploaded to S3",
    ["environment"],
)

DELETE_COUNTER = Counter(
    "srinutechguru_cap03_deletes_total",
    "Total documents deleted from S3",
    ["environment"],
)


def get_s3_client():
    kwargs = {"region_name": AWS_REGION}
    if S3_ENDPOINT_URL:
        kwargs["endpoint_url"] = S3_ENDPOINT_URL
    return boto3.client("s3", **kwargs)


def ensure_bucket_exists(s3):
    try:
        s3.head_bucket(Bucket=S3_BUCKET)
    except ClientError:
        if S3_ENDPOINT_URL:
            create_kwargs = {"Bucket": S3_BUCKET}
            if AWS_REGION != "us-east-1":
                create_kwargs["CreateBucketConfiguration"] = {
                    "LocationConstraint": AWS_REGION
                }
            s3.create_bucket(**create_kwargs)
        else:
            raise


@app.get("/")
def root():
    return {
        "service": "cap03-saas-python-s3-platform",
        "brand": "SrinuTechGuru",
        "environment": APP_ENV,
        "bucket": S3_BUCKET,
        "mode": "localstack" if S3_ENDPOINT_URL else "aws-s3-irsa",
    }


@app.get("/health")
def health():
    return {
        "status": "UP",
        "service": "cap03-saas-python-s3-platform",
        "environment": APP_ENV,
        "bucket": S3_BUCKET,
    }


@app.get("/metrics")
def metrics():
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)


@app.post("/api/files/upload")
async def upload_file(file: UploadFile = File(...)):
    s3 = get_s3_client()
    try:
        ensure_bucket_exists(s3)
        content = await file.read()
        s3.put_object(
            Bucket=S3_BUCKET,
            Key=file.filename,
            Body=content,
            ContentType=file.content_type or "application/octet-stream",
        )
        UPLOAD_COUNTER.labels(environment=APP_ENV).inc()
        return {
            "status": "UPLOADED",
            "bucket": S3_BUCKET,
            "key": file.filename,
            "size_bytes": len(content),
            "environment": APP_ENV,
        }
    except ClientError as exc:
        raise HTTPException(status_code=500, detail=str(exc))


@app.get("/api/files")
def list_files():
    s3 = get_s3_client()
    try:
        ensure_bucket_exists(s3)
        resp = s3.list_objects_v2(Bucket=S3_BUCKET)
        items = [
            {"key": obj["Key"], "size_bytes": obj["Size"]}
            for obj in resp.get("Contents", [])
        ]
        return {"bucket": S3_BUCKET, "count": len(items), "files": items}
    except ClientError as exc:
        raise HTTPException(status_code=500, detail=str(exc))


@app.get("/api/files/{filename}/presign")
def presign_download(filename: str, expires_in: int = 300):
    s3 = get_s3_client()
    try:
        url = s3.generate_presigned_url(
            ClientMethod="get_object",
            Params={"Bucket": S3_BUCKET, "Key": filename},
            ExpiresIn=expires_in,
        )
        return {"key": filename, "expires_in": expires_in, "url": url}
    except ClientError as exc:
        raise HTTPException(status_code=500, detail=str(exc))


@app.delete("/api/files/{filename}")
def delete_file(filename: str):
    s3 = get_s3_client()
    try:
        s3.delete_object(Bucket=S3_BUCKET, Key=filename)
        DELETE_COUNTER.labels(environment=APP_ENV).inc()
        return {"status": "DELETED", "bucket": S3_BUCKET, "key": filename}
    except ClientError as exc:
        raise HTTPException(status_code=500, detail=str(exc))
