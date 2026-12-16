"""
Custom exception handler for consistent API error responses.
"""
from rest_framework.views import exception_handler
from rest_framework.response import Response
from rest_framework import status
import logging

logger = logging.getLogger(__name__)


def custom_exception_handler(exc, context):
    """
    Returns JSON error responses in a consistent format:
    {
        "success": false,
        "error": {
            "code": "error_code",
            "message": "Human readable message",
            "details": {...}
        }
    }
    """
    response = exception_handler(exc, context)

    if response is not None:
        error_data = {
            'success': False,
            'error': {
                'code': _get_error_code(response.status_code),
                'message': _get_error_message(response.data),
                'details': response.data if isinstance(response.data, dict) else {'detail': response.data},
            }
        }
        response.data = error_data
    else:
        # Unhandled exception
        logger.exception("Unhandled exception", exc_info=exc)
        response = Response(
            {
                'success': False,
                'error': {
                    'code': 'internal_server_error',
                    'message': 'An unexpected error occurred. Please try again.',
                    'details': {},
                }
            },
            status=status.HTTP_500_INTERNAL_SERVER_ERROR
        )

    return response


def _get_error_code(status_code):
    codes = {
        400: 'bad_request',
        401: 'unauthorized',
        403: 'forbidden',
        404: 'not_found',
        405: 'method_not_allowed',
        409: 'conflict',
        422: 'validation_error',
        429: 'rate_limit_exceeded',
        500: 'internal_server_error',
    }
    return codes.get(status_code, 'error')


def _get_error_message(data):
    if isinstance(data, dict):
        if 'detail' in data:
            detail = data['detail']
            return str(detail) if hasattr(detail, '__str__') else detail
        if 'non_field_errors' in data:
            errors = data['non_field_errors']
            return str(errors[0]) if errors else 'Validation error'
        # Get first error message from field errors
        for key, value in data.items():
            if isinstance(value, list) and value:
                return f"{key}: {value[0]}"
            elif isinstance(value, str):
                return f"{key}: {value}"
    if isinstance(data, list) and data:
        return str(data[0])
    return 'An error occurred'


class APISuccess:
    """Helper to return consistent success responses."""

    @staticmethod
    def response(data=None, message='Success', status_code=status.HTTP_200_OK, **kwargs):
        response_data = {
            'success': True,
            'message': message,
        }
        if data is not None:
            response_data['data'] = data
        response_data.update(kwargs)
        return Response(response_data, status=status_code)

    @staticmethod
    def created(data=None, message='Created successfully'):
        return APISuccess.response(data=data, message=message, status_code=status.HTTP_201_CREATED)

    @staticmethod
    def deleted(message='Deleted successfully'):
        return Response({'success': True, 'message': message}, status=status.HTTP_200_OK)
