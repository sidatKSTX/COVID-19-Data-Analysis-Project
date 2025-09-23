import json
import boto3
import logging
import os
from datetime import datetime, timedelta
from botocore.exceptions import ClientError

# Configure logging
logger = logging.getLogger()
logger.setLevel(logging.INFO)

# Initialize AWS clients
glue_client = boto3.client('glue')
eventbridge_client = boto3.client('events')

# Configuration
GLUE_JOB_NAME = os.environ.get('GLUE_JOB_NAME', 'covid19-confirmed-test1')
EVENT_BUS_NAME = os.environ.get('EVENT_BUS_NAME', 'default')
MAX_WAIT_TIME_MINUTES = int(os.environ.get('MAX_WAIT_TIME_MINUTES', '60'))

def get_job_run_details(job_run_id):
    """Get detailed information about a specific job run"""
    try:
        response = glue_client.get_job_run(
            JobName=GLUE_JOB_NAME,
            RunId=job_run_id
        )
        
        job_run = response['JobRun']
        logger.info(f"Retrieved job run details for {job_run_id}")
        
        return True, job_run
        
    except ClientError as e:
        if e.response['Error']['Code'] == 'EntityNotFoundException':
            logger.error(f"Job run {job_run_id} not found")
            return False, None
        else:
            logger.error(f"Error retrieving job run details: {str(e)}")
            return False, None

def get_latest_job_run():
    """Get the latest job run for the specified job"""
    try:
        response = glue_client.get_job_runs(
            JobName=GLUE_JOB_NAME,
            MaxResults=1
        )
        
        if 'JobRuns' in response and len(response['JobRuns']) > 0:
            latest_run = response['JobRuns'][0]
            logger.info(f"Latest job run found: {latest_run['Id']}")
            return True, latest_run
        else:
            logger.warning(f"No job runs found for {GLUE_JOB_NAME}")
            return False, None
            
    except ClientError as e:
        logger.error(f"Error retrieving latest job run: {str(e)}")
        return False, None

def analyze_job_status(job_run):
    """Analyze the job run status and provide detailed information"""
    try:
        job_run_id = job_run['Id']
        job_run_state = job_run['JobRunState']
        start_time = job_run.get('StartedOn')
        end_time = job_run.get('CompletedOn')
        
        # Calculate duration
        duration_seconds = None
        if start_time and end_time:
            duration_seconds = (end_time - start_time).total_seconds()
        elif start_time:
            duration_seconds = (datetime.now(start_time.tzinfo) - start_time).total_seconds()
        
        # Get error details if failed
        error_message = None
        failure_reason = None
        if job_run_state in ['FAILED', 'STOPPED', 'TIMEOUT']:
            error_message = job_run.get('ErrorMessage', 'Unknown error')
            failure_reason = job_run.get('FailureReason', 'Unknown failure reason')
        
        # Get job parameters
        job_arguments = job_run.get('Arguments', {})
        
        # Check if job is taking too long
        is_timed_out = False
        if duration_seconds and duration_seconds > (MAX_WAIT_TIME_MINUTES * 60):
            is_timed_out = True
        
        status_analysis = {
            'job_run_id': job_run_id,
            'status': job_run_state,
            'start_time': start_time.isoformat() if start_time else None,
            'end_time': end_time.isoformat() if end_time else None,
            'duration_seconds': duration_seconds,
            'duration_minutes': round(duration_seconds / 60, 2) if duration_seconds else None,
            'error_message': error_message,
            'failure_reason': failure_reason,
            'is_timed_out': is_timed_out,
            'job_arguments': job_arguments,
            'max_wait_time_minutes': MAX_WAIT_TIME_MINUTES
        }
        
        logger.info(f"Job status analysis completed for {job_run_id}")
        return status_analysis
        
    except Exception as e:
        logger.error(f"Error analyzing job status: {str(e)}")
        raise

def check_processed_data_availability():
    """Check if processed data is available in S3"""
    try:
        s3_client = boto3.client('s3')
        bucket_name = os.environ.get('S3_BUCKET', 'projectpro-covid19-test-data1')
        
        # Check if processed data folder exists and contains files
        response = s3_client.list_objects_v2(
            Bucket=bucket_name,
            Prefix='covid19/processedData/',
            MaxKeys=10
        )
        
        if 'Contents' in response:
            files_count = len(response['Contents'])
            total_size = sum(obj['Size'] for obj in response['Contents'])
            
            data_availability = {
                'available': True,
                'files_count': files_count,
                'total_size_bytes': total_size,
                'total_size_mb': round(total_size / (1024 * 1024), 2),
                'files': [obj['Key'] for obj in response['Contents'][:5]]  # First 5 files
            }
        else:
            data_availability = {
                'available': False,
                'files_count': 0,
                'total_size_bytes': 0,
                'total_size_mb': 0,
                'files': []
            }
        
        logger.info(f"Data availability check completed: {data_availability['available']}")
        return data_availability
        
    except Exception as e:
        logger.error(f"Error checking data availability: {str(e)}")
        return {
            'available': False,
            'error': str(e)
        }

def send_eventbridge_event(execution_id, status, details):
    """Send event to EventBridge for backward compatibility"""
    try:
        event = {
            'Source': 'arn:aws:lambda:us-east-2:127214180382:function:covid19GlueJobStatus',
            'DetailType': 'Lambda Function Execution Glue Job Status Check',
            'Detail': json.dumps({
                'status': status,
                'execution_id': execution_id,
                'timestamp': datetime.utcnow().isoformat(),
                'details': details
            })
        }
        
        eventbridge_client.put_events(Entries=[event])
        logger.info("Event sent to EventBridge successfully")
    except Exception as e:
        logger.warning(f"Failed to send EventBridge event: {str(e)}")

def lambda_handler(event, context):
    """Main Lambda handler function"""
    start_time = datetime.utcnow()
    execution_id = event.get('execution_id', 'unknown')
    glue_job_name = event.get('glue_job_name', GLUE_JOB_NAME)
    job_run_id = event.get('job_run_id')
    
    logger.info(f"Starting Glue job status check for execution: {execution_id}")
    logger.info(f"Event: {json.dumps(event)}")
    logger.info(f"Glue job name: {glue_job_name}")
    logger.info(f"Job run ID: {job_run_id}")
    
    try:
        # Step 1: Get job run details
        logger.info("Step 1: Getting job run details...")
        
        if job_run_id:
            # Use provided job run ID
            job_run_found, job_run = get_job_run_details(job_run_id)
            if not job_run_found:
                raise Exception(f"Job run {job_run_id} not found")
        else:
            # Get latest job run
            job_run_found, job_run = get_latest_job_run()
            if not job_run_found:
                raise Exception(f"No job runs found for {glue_job_name}")
        
        # Step 2: Analyze job status
        logger.info("Step 2: Analyzing job status...")
        status_analysis = analyze_job_status(job_run)
        
        # Step 3: Check processed data availability (if job succeeded)
        logger.info("Step 3: Checking processed data availability...")
        data_availability = None
        if status_analysis['status'] == 'SUCCEEDED':
            data_availability = check_processed_data_availability()
        
        # Step 4: Determine overall status and next actions
        logger.info("Step 4: Determining overall status...")
        
        job_status = status_analysis['status']
        overall_status = 'unknown'
        message = 'Job status check completed'
        
        if job_status == 'SUCCEEDED':
            overall_status = 'SUCCEEDED'
            message = 'Glue job completed successfully'
        elif job_status == 'FAILED':
            overall_status = 'FAILED'
            message = f'Glue job failed: {status_analysis.get("error_message", "Unknown error")}'
        elif job_status == 'STOPPED':
            overall_status = 'STOPPED'
            message = f'Glue job was stopped: {status_analysis.get("failure_reason", "Unknown reason")}'
        elif job_status == 'TIMEOUT':
            overall_status = 'TIMEOUT'
            message = 'Glue job timed out'
        elif job_status in ['RUNNING', 'STARTING']:
            overall_status = job_status
            message = f'Glue job is {job_status.lower()}'
        else:
            overall_status = job_status
            message = f'Glue job status: {job_status}'
        
        # Calculate execution time
        execution_time = (datetime.utcnow() - start_time).total_seconds()
        
        # Prepare response
        response = {
            'status': overall_status,
            'message': message,
            'execution_id': execution_id,
            'execution_time_seconds': execution_time,
            'glue_job_name': glue_job_name,
            'job_run_id': status_analysis['job_run_id'],
            'job_status': job_status,
            'status_analysis': status_analysis,
            'data_availability': data_availability,
            'timestamp': datetime.utcnow().isoformat(),
            'next_actions': get_next_actions(overall_status, status_analysis)
        }
        
        # Send EventBridge event for backward compatibility
        if event.get('source') != 'step-functions':
            send_eventbridge_event(execution_id, overall_status, response)
        
        logger.info(f"Glue job status check completed")
        logger.info(f"Response: {json.dumps(response, indent=2)}")
        
        return response
        
    except Exception as e:
        error_response = {
            'status': 'ERROR',
            'message': f"Failed to check Glue job status: {str(e)}",
            'execution_id': execution_id,
            'execution_time_seconds': (datetime.utcnow() - start_time).total_seconds(),
            'glue_job_name': glue_job_name,
            'error': str(e),
            'timestamp': datetime.utcnow().isoformat()
        }
        
        logger.error(f"Glue job status check failed: {str(e)}")
        
        # Send EventBridge event for backward compatibility
        if event.get('source') != 'step-functions':
            send_eventbridge_event(execution_id, 'ERROR', error_response)
        
        raise Exception(f"Glue job status check failed: {str(e)}")

def get_next_actions(status, status_analysis):
    """Determine next actions based on current status"""
    actions = []
    
    if status == 'SUCCEEDED':
        actions.append('Proceed to data analytics in RedShift')
        actions.append('Monitor data quality and completeness')
        actions.append('Schedule next data refresh')
    elif status == 'FAILED':
        actions.append('Investigate error logs in CloudWatch')
        actions.append('Check S3 data availability and permissions')
        actions.append('Verify Glue job configuration')
        actions.append('Consider retrying the job')
    elif status == 'RUNNING':
        actions.append('Continue monitoring job progress')
        actions.append('Check estimated completion time')
        if status_analysis.get('is_timed_out'):
            actions.append('Consider stopping long-running job')
    elif status == 'STOPPED':
        actions.append('Review stop reason and logs')
        actions.append('Determine if restart is needed')
    elif status == 'TIMEOUT':
        actions.append('Review job performance and optimization')
        actions.append('Consider increasing timeout limits')
        actions.append('Check for data processing bottlenecks')
    
    return actions
