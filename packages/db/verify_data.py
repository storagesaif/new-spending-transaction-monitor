#!/usr/bin/env python3
"""Verify database state and user data"""
import asyncio
from sqlalchemy import select, func
from db.database import SessionLocal
from db.models import User, Transaction

async def check_data():
    async with SessionLocal() as session:
        # Count users
        user_count = await session.execute(select(func.count(User.id)))
        print(f'✅ Total users: {user_count.scalar()}')
        
        # Count transactions
        tx_count = await session.execute(select(func.count(Transaction.id)))
        print(f'✅ Total transactions: {tx_count.scalar()}')
        
        # Show sample users with transaction counts
        print('\n📋 Sample users with transaction counts:')
        result = await session.execute(
            select(User.email, User.id)
            .order_by(User.email)
            .limit(10)
        )
        for email, user_id in result:
            tx_result = await session.execute(
                select(func.count(Transaction.id))
                .where(Transaction.user_id == user_id)
            )
            tx_count = tx_result.scalar()
            print(f'  • {email}: {tx_count} transactions')

if __name__ == '__main__':
    asyncio.run(check_data())
